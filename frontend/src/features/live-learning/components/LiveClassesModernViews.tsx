"use client";

import React, { useEffect, useMemo, useRef, useState } from "react";
import { useForm } from "react-hook-form";
import { z } from "zod";
import { zodResolver } from "@hookform/resolvers/zod";
import { RolePanelShell } from "@/features/dashboards/components/RolePanelShell";
import { useCoursesListQuery } from "@/features/courses/hooks/courses.hook";
import {
  useAttendanceSessionsQuery,
  useCancelLiveClassMutation,
  useCreateLiveClassMutation,
  useGenerateAttendanceCodeMutation,
  useIssueLiveJoinTokenMutation,
  useLeaveLiveClassMutation,
  useLiveClassesQuery,
  useLiveClassParticipantsQuery,
  useRecordingsQuery,
  useSubmitAttendanceCodeMutation,
  useUpdateLiveClassMutation,
  useUpdateLiveClassStatusMutation,
} from "../hooks/live-learning.hook";
import {
  LiveClassItem,
  LiveRoomJoinTicket,
} from "../types/live-learning.types";
import { liveLearningService } from "../services/live-learning.service";
import {
  Video,
  Calendar,
  Clock,
  Users,
  Radio,
  LogOut,
  Plus,
  Edit3,
  ExternalLink,
  Trash2,
  PlayCircle,
  CheckCircle2,
  KeyRound,
  X,
  Film,
  Download,
  Upload,
} from "lucide-react";

declare global {
  interface Window {
    JitsiMeetExternalAPI?: new (
      domain: string,
      options: {
        roomName: string;
        jwt?: string;
        width?: string | number;
        height?: string | number;
        parentNode?: HTMLElement | null;
        userInfo?: {
          displayName?: string;
          email?: string;
        };
        configOverwrite?: Record<string, unknown>;
        interfaceConfigOverwrite?: Record<string, unknown>;
      },
    ) => {
      dispose: () => void;
      executeCommand: (command: string, ...args: unknown[]) => void;
      addEventListener?: (event: string, listener: () => void) => void;
      getIFrame?: () => HTMLIFrameElement | null;
    };
  }
}

const scheduleLiveClassSchema = z.object({
  courseId: z.string().uuid("Select a course"),
  title: z.string().trim().min(3, "Session title is required").max(200),
  description: z.string().trim().max(1000).optional(),
  batchLabel: z.string().trim().max(100).optional(),
  recordingEnabled: z.boolean().default(true),
  scheduledStartAt: z.string().min(10, "Start date/time is required"),
  scheduledEndAt: z.string().min(10, "End date/time is required"),
  provider: z
    .enum(["JITSI_MEET", "YOUTUBE_LIVE", "HMS_100MS"])
    .default("JITSI_MEET"),
  youtubeLiveUrlOrId: z.string().trim().max(255).optional(),
});
type ScheduleLiveClassValues = z.infer<typeof scheduleLiveClassSchema>;

function formatIstDateTime(iso: string) {
  try {
    return new Date(iso).toLocaleString("en-IN", {
      timeZone: "Asia/Kolkata",
      day: "2-digit",
      month: "short",
      year: "numeric",
      hour: "2-digit",
      minute: "2-digit",
    });
  } catch {
    return iso;
  }
}

function toLocalInputValue(iso: string) {
  try {
    const d = new Date(iso);
    const pad = (n: number) => String(n).padStart(2, "0");
    return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(
      d.getHours(),
    )}:${pad(d.getMinutes())}`;
  } catch {
    return "";
  }
}

// ============================================================================
// PHASE 15 FIXED: CUSTOM-DOMAIN SELF-HOSTED JITSI MEET & YOUTUBE LIVE STAGE
// - Passes Prosody HS256 `jwt` when `ticket.jwtEnabled` is true
// - Uses `ticket.jitsiDomain` (e.g. meet.saampark.edu.in) directly
// - Auto-tracks leave on `videoConferenceLeft` / `readyToClose`
// - Hides fallback server switcher from students
// ============================================================================

export function InteractiveJitsiAndYouTubeStudioStage({
  ticket,
  role,
  courseId,
  onLeave,
  isLeaving,
  fullScreenLayout = false,
}: {
  ticket: LiveRoomJoinTicket;
  role: "ADMIN" | "TEACHER" | "STUDENT";
  courseId?: string;
  onLeave: () => void;
  isLeaving: boolean;
  fullScreenLayout?: boolean;
}) {
  const jitsiMountRef = useRef<HTMLDivElement | null>(null);
  const jitsiApiRef = useRef<{
    dispose: () => void;
    executeCommand: (cmd: string, ...args: unknown[]) => void;
    addEventListener?: (event: string, listener: () => void) => void;
    getIFrame?: () => HTMLIFrameElement | null;
  } | null>(null);
  const hasAutoLeftRef = useRef(false);
  const onLeaveRef = useRef(onLeave);
  onLeaveRef.current = onLeave;

  const effectiveCourseId = courseId || ticket.courseId;
  const primaryDomain = ticket.jitsiDomain || "meet.saampark.com";
  const [selectedJitsiDomain, setSelectedJitsiDomain] =
    useState<string>(primaryDomain);
  const [useDirectIframeFallback, setUseDirectIframeFallback] =
    useState<boolean>(false);
  const [jitsiLoadError, setJitsiLoadError] = useState<string | null>(null);

  // Anchor elapsed class timer to backend sessionStartedAt (adjusted for client/server clock skew)
  // so rejoining or refreshing never resets elapsed time to 00:00.
  const clockSkewMsRef = useRef<number>(
    ticket.serverNow ? Date.now() - new Date(ticket.serverNow).getTime() : 0,
  );
  const computeElapsedSeconds = () => {
    if (!ticket.sessionStartedAt) return 0;
    const startMs = new Date(ticket.sessionStartedAt).getTime();
    if (Number.isNaN(startMs)) return 0;
    const adjustedNowMs = Date.now() - clockSkewMsRef.current;
    return Math.max(0, Math.floor((adjustedNowMs - startMs) / 1000));
  };
  const [elapsedSeconds, setElapsedSeconds] = useState<number>(() =>
    computeElapsedSeconds(),
  );

  // In-room Attendance integration (polls every 15s so student sees new codes automatically)
  const { data: sessions = [] } = useAttendanceSessionsQuery(undefined, {
    refetchInterval: 15_000,
  });
  const generateCodeMutation = useGenerateAttendanceCodeMutation();
  const submitCodeMutation = useSubmitAttendanceCodeMutation();
  const [inRoomGeneratedCode, setInRoomGeneratedCode] = useState<string | null>(
    null,
  );
  const [inRoomCodeInput, setInRoomCodeInput] = useState("");
  const [inRoomAttendanceMsg, setInRoomAttendanceMsg] = useState<string | null>(
    null,
  );

  const jitsiRoomName = ticket.jitsiRoomName || ticket.providerRoomId;
  const displayName =
    ticket.participantDisplayName ||
    (role === "TEACHER"
      ? "Instructor"
      : role === "ADMIN"
        ? "Admin"
        : "Student");
  const participantEmail = ticket.participantEmail || "";
  const shouldAttachJwt = Boolean(
    ticket.jwtEnabled && ticket.token && selectedJitsiDomain === primaryDomain,
  );

  const jwtQuery = shouldAttachJwt
    ? `?jwt=${encodeURIComponent(ticket.token)}`
    : "";
  const directJitsiEmbedUrl = `https://${selectedJitsiDomain}/${encodeURIComponent(
    jitsiRoomName,
  )}${jwtQuery}#userInfo.displayName="${encodeURIComponent(
    displayName,
  )}"&config.prejoinPageEnabled=false&config.startWithAudioMuted=false&config.startAudioMuted=9999&interfaceConfig.DISABLE_VIDEO_BACKGROUND=true`;

  useEffect(() => {
    setSelectedJitsiDomain(primaryDomain);
    setUseDirectIframeFallback(false);
    setJitsiLoadError(null);
    hasAutoLeftRef.current = false;
    clockSkewMsRef.current = ticket.serverNow
      ? Date.now() - new Date(ticket.serverNow).getTime()
      : 0;
    setElapsedSeconds(computeElapsedSeconds());
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [primaryDomain, ticket.liveClassId, ticket.sessionStartedAt]);

  useEffect(() => {
    const timer = window.setInterval(() => {
      if (ticket.sessionStartedAt) {
        setElapsedSeconds(computeElapsedSeconds());
      } else {
        setElapsedSeconds((prev) => prev + 1);
      }
    }, 1000);
    return () => window.clearInterval(timer);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [ticket.sessionStartedAt]);

  useEffect(() => {
    if (
      ticket.provider === "YOUTUBE_LIVE" ||
      useDirectIframeFallback ||
      typeof window === "undefined" ||
      !jitsiMountRef.current
    ) {
      return;
    }

    let cancelled = false;

    const triggerAutoLeave = () => {
      if (hasAutoLeftRef.current) return;
      hasAutoLeftRef.current = true;
      onLeaveRef.current();
    };

    const toolbarButtons =
      role === "STUDENT"
        ? [
            "microphone",
            "camera",
            "desktop",
            "chat",
            "raisehand",
            "participants-pane",
            "tileview",
            "whiteboard",
            "fullscreen",
            "settings",
            "hangup",
          ]
        : [
            "microphone",
            "camera",
            "desktop",
            "chat",
            "raisehand",
            "participants-pane",
            "tileview",
            "whiteboard",
            "localrecording",
            "mute-everyone",
            "security",
            "fullscreen",
            "settings",
            "hangup",
          ];

    const mountJitsiWidget = () => {
      if (cancelled || !jitsiMountRef.current || !window.JitsiMeetExternalAPI)
        return;
      if (jitsiApiRef.current) {
        try {
          jitsiApiRef.current.dispose();
        } catch {
          // ignore dispose error
        }
        jitsiApiRef.current = null;
      }
      jitsiMountRef.current.innerHTML = "";

      try {
        const api = new window.JitsiMeetExternalAPI(selectedJitsiDomain, {
          roomName: jitsiRoomName,
          ...(shouldAttachJwt ? { jwt: ticket.token } : {}),
          width: "100%",
          height: fullScreenLayout ? "100%" : 580,
          parentNode: jitsiMountRef.current,
          userInfo: {
            displayName,
            email: participantEmail,
          },
          configOverwrite: {
            prejoinPageEnabled: false,
            prejoinConfig: { enabled: false },
            // Ensure student & teacher microphones are unmuted and acquired on join
            startWithAudioMuted: false,
            startAudioMuted: 9999,
            startWithVideoMuted: role === "STUDENT",
            disableInitialGUM: false,
            disableAudioLevels: false,
            enableNoAudioDetection: true,
            enableNoisyMicDetection: true,
            disableDeepLinking: true,
            // Collaborative Excalidraw Whiteboard & Local Browser Recording
            whiteboard: {
              enabled: true,
              collabServerBaseUrl: "https://excalidraw-backend.jitsi.net",
            },
            localRecording: {
              disable: role === "STUDENT",
              notifyAllParticipants: true,
            },
            toolbarButtons,
          },
          interfaceConfigOverwrite: {
            SHOW_JITSI_WATERMARK: false,
            SHOW_WATERMARK_FOR_GUESTS: false,
            DEFAULT_REMOTE_DISPLAY_NAME: "Participant",
            // Disables <canvas id="largeVideoBackground"> blur on portrait/mobile screens
            DISABLE_VIDEO_BACKGROUND: true,
            VIDEO_LAYOUT_FIT: "both",
          },
        });

        // Explicitly grant camera/microphone/screen-share permissions on the generated iframe
        const iframe = api.getIFrame?.();
        if (iframe) {
          iframe.setAttribute(
            "allow",
            "camera; microphone; fullscreen; display-capture; autoplay; clipboard-write",
          );
          iframe.style.width = "100%";
          iframe.style.height = "100%";
          iframe.style.border = "0";
        }

        api.addEventListener?.("videoConferenceLeft", triggerAutoLeave);
        api.addEventListener?.("readyToClose", triggerAutoLeave);
        jitsiApiRef.current = api;
        setJitsiLoadError(null);
      } catch {
        setJitsiLoadError(
          `Could not initialize Jitsi IFrame API on ${selectedJitsiDomain}.`,
        );
        setUseDirectIframeFallback(true);
      }
    };

    const scriptId = `jitsi-external-api-${selectedJitsiDomain.replace(/[^a-zA-Z0-9]/g, "-")}`;
    const existingScript = document.getElementById(
      scriptId,
    ) as HTMLScriptElement | null;

    if (window.JitsiMeetExternalAPI && existingScript) {
      mountJitsiWidget();
    } else {
      const script = document.createElement("script");
      script.id = scriptId;
      script.src = `https://${selectedJitsiDomain}/external_api.js`;
      script.async = true;
      script.onload = () => mountJitsiWidget();
      script.onerror = () => {
        setJitsiLoadError(
          `Could not load https://${selectedJitsiDomain}/external_api.js.`,
        );
        setUseDirectIframeFallback(true);
      };
      document.body.appendChild(script);
    }

    return () => {
      cancelled = true;
      if (jitsiApiRef.current) {
        try {
          jitsiApiRef.current.dispose();
        } catch {
          // ignore
        }
        jitsiApiRef.current = null;
      }
    };
  }, [
    ticket.provider,
    ticket.token,
    shouldAttachJwt,
    selectedJitsiDomain,
    jitsiRoomName,
    displayName,
    participantEmail,
    role,
    fullScreenLayout,
    useDirectIframeFallback,
  ]);

  const formatElapsed = (sec: number) => {
    const h = Math.floor(sec / 3600);
    const m = Math.floor((sec % 3600) / 60)
      .toString()
      .padStart(2, "0");
    const s = (sec % 60).toString().padStart(2, "0");
    return h > 0 ? `${h}:${m}:${s}` : `${m}:${s}`;
  };

  // Strictly match an active, UNEXPIRED session (prioritizing this liveClassId)
  const activeUnexpiredSessions = sessions.filter(
    (s) =>
      s.status === "OPEN" &&
      !s.isCodeExpired &&
      (!effectiveCourseId || s.courseId === effectiveCourseId),
  );
  const openSession =
    activeUnexpiredSessions.find((s) => s.liveClassId === ticket.liveClassId) ||
    activeUnexpiredSessions[0];

  const stageHeightClass = fullScreenLayout
    ? "flex-1 min-h-[70vh]"
    : "h-[580px]";

  return (
    <div
      className={
        fullScreenLayout
          ? "flex flex-col h-screen w-screen bg-slate-950 text-white p-3 sm:p-4 gap-3 overflow-hidden"
          : "rounded-2xl border border-emerald-500/50 bg-slate-950 text-white p-4 sm:p-5 shadow-xl space-y-4"
      }
    >
      <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-800 pb-2.5 shrink-0">
        <div className="flex flex-wrap items-center gap-2">
          <span className="px-2.5 py-1 rounded-full text-xs font-bold bg-rose-600 text-white flex items-center gap-1.5">
            <Radio className="w-3.5 h-3.5" /> LIVE ·{" "}
            {formatElapsed(elapsedSeconds)}
          </span>
          <span className="font-semibold text-sm text-white">
            {ticket.title}
          </span>
          <span className="px-2 py-0.5 rounded bg-slate-800 text-xs text-slate-300">
            {ticket.courseCode || ticket.courseTitle}
          </span>
          {role !== "STUDENT" && ticket.provider !== "YOUTUBE_LIVE" && (
            <span className="px-2 py-0.5 rounded bg-emerald-500/15 text-emerald-300 text-xs font-mono">
              {selectedJitsiDomain} {shouldAttachJwt ? "· JWT" : ""}
            </span>
          )}
        </div>

        <div className="flex flex-wrap items-center gap-2">
          {ticket.provider !== "YOUTUBE_LIVE" && (
            <a
              href={`https://${selectedJitsiDomain}/${encodeURIComponent(jitsiRoomName)}${jwtQuery}#config.startWithAudioMuted=false&interfaceConfig.DISABLE_VIDEO_BACKGROUND=true`}
              target="_blank"
              rel="noopener noreferrer"
              className="px-3 py-1.5 rounded-lg text-xs font-semibold bg-slate-800 hover:bg-slate-700 text-cyan-300 border border-slate-700 inline-flex items-center gap-1.5"
            >
              <ExternalLink className="w-3.5 h-3.5" /> Direct Room Link
            </a>
          )}
          <button
            type="button"
            disabled={isLeaving}
            onClick={() => {
              hasAutoLeftRef.current = true;
              if (jitsiApiRef.current) {
                try {
                  jitsiApiRef.current.dispose();
                } catch {
                  // ignore
                }
                jitsiApiRef.current = null;
              }
              onLeaveRef.current();
            }}
            className="px-3.5 py-1.5 rounded-lg text-xs font-bold bg-rose-600 hover:bg-rose-500 text-white inline-flex items-center gap-1.5 cursor-pointer"
          >
            <LogOut className="w-3.5 h-3.5" />
            {isLeaving ? "Leaving..." : "Leave Class"}
          </button>
        </div>
      </div>

      {jitsiLoadError && (
        <div className="rounded-lg border border-amber-500/40 bg-amber-500/10 px-3 py-2 text-xs text-amber-200 flex items-center justify-between gap-2 shrink-0">
          <span>{jitsiLoadError} Switched to direct embed fallback.</span>
          {role !== "STUDENT" && (
            <button
              type="button"
              onClick={() => {
                setUseDirectIframeFallback(false);
                setJitsiLoadError(null);
              }}
              className="underline font-semibold cursor-pointer"
            >
              Retry IFrame API
            </button>
          )}
        </div>
      )}

      <div
        className={`w-full overflow-hidden rounded-xl border border-slate-800 bg-black ${stageHeightClass}`}
      >
        {ticket.provider === "YOUTUBE_LIVE" && ticket.youtubeEmbedUrl ? (
          <iframe
            src={ticket.youtubeEmbedUrl}
            title={ticket.title}
            className="w-full h-full border-0"
            allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; fullscreen"
            allowFullScreen
          />
        ) : useDirectIframeFallback ? (
          <iframe
            src={directJitsiEmbedUrl}
            title={ticket.title}
            className="w-full h-full border-0"
            allow="camera; microphone; fullscreen; display-capture; autoplay; clipboard-write"
            allowFullScreen
          />
        ) : (
          <div ref={jitsiMountRef} className="w-full h-full" />
        )}
      </div>

      {/* In-Room Attendance Strip */}
      <div className="flex flex-wrap items-center justify-between gap-3 rounded-xl bg-slate-900 border border-slate-800 px-4 py-2.5 text-xs shrink-0">
        <div className="flex items-center gap-2 text-slate-300">
          <KeyRound className="w-4 h-4 text-cyan-400" />
          <span className="font-semibold">In-Room Attendance</span>
          {inRoomAttendanceMsg && (
            <span className="text-emerald-300 font-medium">
              {inRoomAttendanceMsg}
            </span>
          )}
        </div>

        {role === "STUDENT" ? (
          openSession ? (
            openSession.myRecord ? (
              <span className="text-emerald-400 font-semibold">
                Marked {openSession.myRecord.status}
              </span>
            ) : (
              <div className="flex items-center gap-2">
                <input
                  type="text"
                  maxLength={6}
                  placeholder="6-digit code"
                  value={inRoomCodeInput}
                  onChange={(e) =>
                    setInRoomCodeInput(
                      e.target.value.replace(/\D/g, "").slice(0, 6),
                    )
                  }
                  className="w-28 rounded-lg bg-slate-950 border border-slate-700 px-2.5 py-1.5 text-white font-mono"
                />
                <button
                  type="button"
                  disabled={
                    inRoomCodeInput.length !== 6 || submitCodeMutation.isPending
                  }
                  onClick={async () => {
                    try {
                      await submitCodeMutation.mutateAsync({
                        sessionId: openSession.id,
                        code: inRoomCodeInput,
                      });
                      setInRoomAttendanceMsg("Attendance marked.");
                      setInRoomCodeInput("");
                    } catch (err: unknown) {
                      setInRoomAttendanceMsg(
                        err instanceof Error
                          ? err.message
                          : "Invalid or expired code.",
                      );
                    }
                  }}
                  className="px-3 py-1.5 rounded-lg bg-emerald-600 hover:bg-emerald-500 text-white font-semibold disabled:opacity-50 cursor-pointer"
                >
                  Mark Present
                </button>
              </div>
            )
          ) : (
            <span className="text-slate-400">
              No active attendance code right now.
            </span>
          )
        ) : (
          <div className="flex items-center gap-2">
            {inRoomGeneratedCode && (
              <span className="px-3 py-1 rounded-lg bg-emerald-500/20 text-emerald-300 font-mono font-bold tracking-widest">
                {inRoomGeneratedCode}
              </span>
            )}
            <button
              type="button"
              disabled={!effectiveCourseId || generateCodeMutation.isPending}
              onClick={async () => {
                if (!effectiveCourseId) return;
                try {
                  const res = await generateCodeMutation.mutateAsync({
                    courseId: effectiveCourseId,
                    liveClassId: ticket.liveClassId,
                    expiryMinutes: 15,
                  });
                  setInRoomGeneratedCode(res.generatedCode);
                  const expIst = new Date(res.codeExpiresAt).toLocaleTimeString(
                    "en-IN",
                    {
                      timeZone: "Asia/Kolkata",
                      hour: "2-digit",
                      minute: "2-digit",
                    },
                  );
                  setInRoomAttendanceMsg(
                    `Code active until ${expIst} IST (15 min).`,
                  );
                } catch {
                  setInRoomAttendanceMsg("Could not generate attendance code.");
                }
              }}
              className="px-3 py-1.5 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white font-semibold disabled:opacity-50 cursor-pointer"
            >
              Generate Attendance Code
            </button>
          </div>
        )}
      </div>
    </div>
  );
}

// ============================================================================
// REDESIGNED TEACHER / ADMIN LIVE CLASSES (4 KPIs + 6 TABS) & STUDENT LIVE CLASSES
// ============================================================================

type TeacherLiveTab =
  | "overview"
  | "schedule"
  | "create"
  | "live"
  | "history"
  | "recordings";

type StudentLiveTab = "live" | "upcoming" | "completed";

export function RoleLiveClassesView({
  role,
  activeKey = "live-classes",
}: {
  role: "ADMIN" | "TEACHER" | "STUDENT";
  activeKey?: string;
}) {
  const { data: liveClasses = [], isLoading, error } = useLiveClassesQuery();
  const { data: coursesData } = useCoursesListQuery();
  const courses = Array.isArray(coursesData)
    ? coursesData
    : (coursesData?.items ?? []);
  const { data: recordings = [] } = useRecordingsQuery();

  const createMutation = useCreateLiveClassMutation();
  const updateMutation = useUpdateLiveClassMutation();
  const cancelMutation = useCancelLiveClassMutation();
  const statusMutation = useUpdateLiveClassStatusMutation();
  const joinMutation = useIssueLiveJoinTokenMutation();
  const leaveMutation = useLeaveLiveClassMutation();

  const [teacherTab, setTeacherTab] = useState<TeacherLiveTab>(
    activeKey === "class-schedule" ? "schedule" : "overview",
  );
  const [studentTab, setStudentTab] = useState<StudentLiveTab>("live");
  const [courseFilter, setCourseFilter] = useState<string>("");
  const [activeTicket, setActiveTicket] = useState<LiveRoomJoinTicket | null>(
    null,
  );
  const [activeLiveClassCourseId, setActiveLiveClassCourseId] = useState<
    string | undefined
  >();
  const [selectedParticipantsClassId, setSelectedParticipantsClassId] =
    useState<string>("");
  const [editingClass, setEditingClass] = useState<LiveClassItem | null>(null);
  const [feedback, setFeedback] = useState<string | null>(null);

  const { data: participants = [] } = useLiveClassParticipantsQuery(
    selectedParticipantsClassId,
  );

  const form = useForm<ScheduleLiveClassValues>({
    resolver: zodResolver(scheduleLiveClassSchema),
    defaultValues: {
      provider: "JITSI_MEET",
      recordingEnabled: true,
    },
  });

  const editForm = useForm<Partial<ScheduleLiveClassValues>>();

  const filteredClasses = useMemo(() => {
    return liveClasses.filter(
      (lc) => !courseFilter || lc.courseId === courseFilter,
    );
  }, [liveClasses, courseFilter]);

  const liveNow = useMemo(
    () => filteredClasses.filter((lc) => lc.status === "LIVE"),
    [filteredClasses],
  );
  const upcoming = useMemo(
    () => filteredClasses.filter((lc) => lc.status === "SCHEDULED"),
    [filteredClasses],
  );
  const history = useMemo(
    () =>
      filteredClasses.filter(
        (lc) => lc.status === "ENDED" || lc.status === "CANCELLED",
      ),
    [filteredClasses],
  );
  const totalParticipants = useMemo(
    () => filteredClasses.reduce((sum, lc) => sum + lc.participantCount, 0),
    [filteredClasses],
  );

  const handleJoin = async (lc: LiveClassItem) => {
    setFeedback(null);
    // Open the live classroom in a dedicated browser tab so switching tabs/pages
    // in the main LMS dashboard never disconnects the user from the live class.
    const roomUrl = `/live-room/${encodeURIComponent(lc.id)}?role=${encodeURIComponent(role)}&courseId=${encodeURIComponent(lc.courseId)}`;
    const popup = window.open(roomUrl, "_blank", "noopener");
    if (popup) {
      setFeedback("Live classroom opened in a new tab.");
      return;
    }
    // Fallback to inline classroom only if browser popup blocker prevented opening a new tab
    try {
      const ticket = await joinMutation.mutateAsync(lc.id);
      setActiveTicket(ticket);
      setActiveLiveClassCourseId(lc.courseId);
    } catch (err: unknown) {
      setFeedback(
        err instanceof Error ? err.message : "Unable to join live class.",
      );
    }
  };

  const handleLeave = async () => {
    if (!activeTicket) return;
    try {
      await leaveMutation.mutateAsync(activeTicket.liveClassId);
    } catch {
      // ignore if already left
    } finally {
      setActiveTicket(null);
      setActiveLiveClassCourseId(undefined);
    }
  };

  const handleCreateSubmit = form.handleSubmit(async (values) => {
    setFeedback(null);
    try {
      await createMutation.mutateAsync({
        courseId: values.courseId,
        title: values.title,
        description: values.description || undefined,
        batchLabel: values.batchLabel || undefined,
        recordingEnabled: values.recordingEnabled,
        scheduledStartAt: new Date(values.scheduledStartAt).toISOString(),
        scheduledEndAt: new Date(values.scheduledEndAt).toISOString(),
        provider: values.provider,
        youtubeLiveUrlOrId: values.youtubeLiveUrlOrId || undefined,
      });
      form.reset({ provider: "JITSI_MEET", recordingEnabled: true });
      setFeedback("Live class scheduled.");
      setTeacherTab("schedule");
    } catch (err: unknown) {
      setFeedback(
        err instanceof Error ? err.message : "Failed to schedule live class.",
      );
    }
  });

  const handleEditSubmit = editForm.handleSubmit(async (values) => {
    if (!editingClass) return;
    setFeedback(null);
    try {
      await updateMutation.mutateAsync({
        liveClassId: editingClass.id,
        payload: {
          title: values.title,
          description: values.description,
          batchLabel: values.batchLabel,
          recordingEnabled: values.recordingEnabled,
          scheduledStartAt: values.scheduledStartAt
            ? new Date(values.scheduledStartAt).toISOString()
            : undefined,
          scheduledEndAt: values.scheduledEndAt
            ? new Date(values.scheduledEndAt).toISOString()
            : undefined,
        },
      });
      setEditingClass(null);
      setFeedback("Live class updated.");
    } catch (err: unknown) {
      setFeedback(
        err instanceof Error ? err.message : "Failed to update live class.",
      );
    }
  });

  const renderSessionRow = (lc: LiveClassItem) => (
    <div
      key={lc.id}
      className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3"
    >
      <div className="space-y-1">
        <div className="flex flex-wrap items-center gap-2">
          <span
            className={`px-2 py-0.5 rounded-full text-[11px] font-bold ${
              lc.status === "LIVE"
                ? "bg-rose-500/15 text-rose-600 dark:text-rose-400"
                : lc.status === "SCHEDULED"
                  ? "bg-cyan-500/15 text-cyan-700 dark:text-cyan-300"
                  : lc.status === "ENDED"
                    ? "bg-emerald-500/15 text-emerald-700 dark:text-emerald-300"
                    : "bg-slate-500/15 text-slate-500"
            }`}
          >
            {lc.status}
          </span>
          <span className="text-xs font-mono text-slate-500 dark:text-slate-400">
            {lc.courseCode}
          </span>
          {lc.batchLabel && (
            <span className="px-2 py-0.5 rounded bg-indigo-500/10 text-indigo-600 dark:text-indigo-300 text-[11px] font-medium">
              {lc.batchLabel}
            </span>
          )}
        </div>
        <h3 className="font-semibold text-slate-900 dark:text-white text-sm sm:text-base">
          {lc.title}
        </h3>
        <div className="flex flex-wrap items-center gap-3 text-xs text-slate-500 dark:text-slate-400">
          <span className="inline-flex items-center gap-1">
            <Calendar className="w-3.5 h-3.5" />{" "}
            {formatIstDateTime(lc.scheduledStartAt)}
          </span>
          <span className="inline-flex items-center gap-1">
            <Users className="w-3.5 h-3.5" /> {lc.participantCount} joined
          </span>
          <span>{lc.teacherName}</span>
        </div>
      </div>

      <div className="flex flex-wrap items-center gap-2">
        {(lc.status === "LIVE" || lc.status === "SCHEDULED") && (
          <button
            type="button"
            disabled={joinMutation.isPending}
            onClick={() => void handleJoin(lc)}
            className={`px-3.5 py-2 rounded-lg text-xs font-bold inline-flex items-center gap-1.5 cursor-pointer ${
              lc.status === "LIVE"
                ? "bg-emerald-600 hover:bg-emerald-500 text-white"
                : "bg-cyan-600 hover:bg-cyan-500 text-white"
            }`}
          >
            <Video className="w-3.5 h-3.5" />
            {role === "STUDENT"
              ? lc.status === "LIVE"
                ? "Join Live Class"
                : "Enter Classroom"
              : lc.status === "LIVE"
                ? "Rejoin Room"
                : "Start & Join"}
          </button>
        )}

        {role !== "STUDENT" && lc.status === "LIVE" && (
          <button
            type="button"
            onClick={() =>
              void statusMutation.mutateAsync({
                liveClassId: lc.id,
                status: "ENDED",
              })
            }
            className="px-3 py-2 rounded-lg text-xs font-semibold bg-amber-600 hover:bg-amber-500 text-white cursor-pointer"
          >
            End Session
          </button>
        )}

        {role !== "STUDENT" && lc.status === "SCHEDULED" && (
          <>
            <button
              type="button"
              onClick={() => {
                setEditingClass(lc);
                editForm.reset({
                  title: lc.title,
                  description: lc.description || "",
                  batchLabel: lc.batchLabel || "",
                  recordingEnabled: lc.recordingEnabled ?? true,
                  scheduledStartAt: toLocalInputValue(lc.scheduledStartAt),
                  scheduledEndAt: toLocalInputValue(lc.scheduledEndAt),
                });
              }}
              className="p-2 rounded-lg border border-slate-200 dark:border-slate-700 hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-700 dark:text-slate-200 cursor-pointer"
              title="Edit / Reschedule"
            >
              <Edit3 className="w-3.5 h-3.5" />
            </button>
            <button
              type="button"
              onClick={() => void cancelMutation.mutateAsync(lc.id)}
              className="p-2 rounded-lg border border-rose-200 dark:border-rose-900/60 hover:bg-rose-50 dark:hover:bg-rose-950/50 text-rose-600 dark:text-rose-400 cursor-pointer"
              title="Cancel Class"
            >
              <Trash2 className="w-3.5 h-3.5" />
            </button>
          </>
        )}

        {role !== "STUDENT" && (
          <button
            type="button"
            onClick={() =>
              setSelectedParticipantsClassId(
                selectedParticipantsClassId === lc.id ? "" : lc.id,
              )
            }
            className="px-2.5 py-2 rounded-lg text-xs font-medium border border-slate-200 dark:border-slate-700 hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-700 dark:text-slate-300 cursor-pointer"
          >
            Attendance ({lc.participantCount})
          </button>
        )}
      </div>
    </div>
  );

  return (
    <RolePanelShell
      role={role}
      activeKey={activeKey}
      title={role === "STUDENT" ? "Live Classes" : "Live Classes & Scheduling"}
    >
      <div className="space-y-5">
        {feedback && (
          <div className="rounded-xl border border-cyan-500/40 bg-cyan-500/10 px-4 py-2.5 text-sm text-cyan-800 dark:text-cyan-200 flex items-center justify-between">
            <span>{feedback}</span>
            <button
              type="button"
              onClick={() => setFeedback(null)}
              className="cursor-pointer"
            >
              <X className="w-4 h-4" />
            </button>
          </div>
        )}

        {activeTicket && (
          <InteractiveJitsiAndYouTubeStudioStage
            ticket={activeTicket}
            role={role}
            courseId={activeLiveClassCourseId}
            onLeave={() => void handleLeave()}
            isLeaving={leaveMutation.isPending}
          />
        )}

        {/* Filter Bar */}
        <div className="flex flex-wrap items-center justify-between gap-3">
          <select
            value={courseFilter}
            onChange={(e) => setCourseFilter(e.target.value)}
            className="rounded-lg border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900 px-3 py-2 text-sm text-slate-900 dark:text-white"
          >
            <option value="">All Courses</option>
            {courses.map((c) => (
              <option key={c.id} value={c.id}>
                {c.code} — {c.title}
              </option>
            ))}
          </select>

          {role !== "STUDENT" && (
            <button
              type="button"
              onClick={() => setTeacherTab("create")}
              className="px-4 py-2 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-sm font-semibold inline-flex items-center gap-1.5 cursor-pointer"
            >
              <Plus className="w-4 h-4" /> Schedule a Class
            </button>
          )}
        </div>

        {/* Role-Specific Layout */}
        {role === "STUDENT" ? (
          <div className="space-y-4">
            <div className="flex gap-2 border-b border-slate-200 dark:border-slate-800 pb-2">
              {(
                [
                  { id: "live", label: `Live Now (${liveNow.length})` },
                  { id: "upcoming", label: `Upcoming (${upcoming.length})` },
                  { id: "completed", label: `Completed (${history.length})` },
                ] as const
              ).map((tab) => (
                <button
                  key={tab.id}
                  type="button"
                  onClick={() => setStudentTab(tab.id)}
                  className={`px-3.5 py-1.5 rounded-lg text-xs font-semibold cursor-pointer ${
                    studentTab === tab.id
                      ? "bg-cyan-600 text-white"
                      : "text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800"
                  }`}
                >
                  {tab.label}
                </button>
              ))}
            </div>

            {isLoading ? (
              <div className="text-sm text-slate-500 py-8 text-center">
                Loading live classes...
              </div>
            ) : error ? (
              <div className="text-sm text-rose-500 py-8 text-center">
                Failed to load live classes.
              </div>
            ) : (
              <div className="space-y-3">
                {(studentTab === "live"
                  ? liveNow
                  : studentTab === "upcoming"
                    ? upcoming
                    : history
                ).length === 0 ? (
                  <div className="rounded-xl border border-dashed border-slate-300 dark:border-slate-800 p-8 text-center text-sm text-slate-500">
                    No {studentTab} classes found.
                  </div>
                ) : (
                  (studentTab === "live"
                    ? liveNow
                    : studentTab === "upcoming"
                      ? upcoming
                      : history
                  ).map(renderSessionRow)
                )}
              </div>
            )}
          </div>
        ) : (
          <div className="space-y-5">
            {/* 4 KPI Cards */}
            <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
              {[
                { label: "Scheduled", value: upcoming.length, icon: Calendar },
                { label: "Live Now", value: liveNow.length, icon: Radio },
                {
                  label: "Completed / Past",
                  value: history.length,
                  icon: CheckCircle2,
                },
                { label: "Total Joins", value: totalParticipants, icon: Users },
              ].map((kpi) => (
                <div
                  key={kpi.label}
                  className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4"
                >
                  <div className="flex items-center justify-between text-xs text-slate-500 dark:text-slate-400">
                    <span>{kpi.label}</span>
                    <kpi.icon className="w-4 h-4 text-cyan-500" />
                  </div>
                  <div className="mt-1 text-2xl font-bold text-slate-900 dark:text-white">
                    {kpi.value}
                  </div>
                </div>
              ))}
            </div>

            {/* 6 Teacher Tabs */}
            <div className="flex flex-wrap gap-1.5 border-b border-slate-200 dark:border-slate-800 pb-2">
              {(
                [
                  { id: "overview", label: "Overview" },
                  { id: "schedule", label: `My Schedule (${upcoming.length})` },
                  { id: "create", label: "Schedule a Class" },
                  { id: "live", label: `Live Classes (${liveNow.length})` },
                  { id: "history", label: `Class History (${history.length})` },
                  {
                    id: "recordings",
                    label: `Recordings (${recordings.length})`,
                  },
                ] as const
              ).map((tab) => (
                <button
                  key={tab.id}
                  type="button"
                  onClick={() => setTeacherTab(tab.id)}
                  className={`px-3 py-1.5 rounded-lg text-xs font-semibold cursor-pointer ${
                    teacherTab === tab.id
                      ? "bg-cyan-600 text-white"
                      : "text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800"
                  }`}
                >
                  {tab.label}
                </button>
              ))}
            </div>

            {teacherTab === "create" ? (
              <form
                onSubmit={handleCreateSubmit}
                className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-5 grid grid-cols-1 md:grid-cols-2 gap-4"
              >
                <div>
                  <label className="block text-xs font-semibold mb-1 text-slate-700 dark:text-slate-300">
                    Course
                  </label>
                  <select
                    {...form.register("courseId")}
                    className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                  >
                    <option value="">Select course...</option>
                    {courses.map((c) => (
                      <option key={c.id} value={c.id}>
                        {c.code} — {c.title}
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <label className="block text-xs font-semibold mb-1 text-slate-700 dark:text-slate-300">
                    Session Title
                  </label>
                  <input
                    {...form.register("title")}
                    placeholder="e.g. Organic Chemistry Doubt Revision"
                    className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                  />
                </div>

                <div>
                  <label className="block text-xs font-semibold mb-1 text-slate-700 dark:text-slate-300">
                    Start Time (IST)
                  </label>
                  <input
                    type="datetime-local"
                    {...form.register("scheduledStartAt")}
                    className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                  />
                </div>

                <div>
                  <label className="block text-xs font-semibold mb-1 text-slate-700 dark:text-slate-300">
                    End Time (IST)
                  </label>
                  <input
                    type="datetime-local"
                    {...form.register("scheduledEndAt")}
                    className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                  />
                </div>

                <div>
                  <label className="block text-xs font-semibold mb-1 text-slate-700 dark:text-slate-300">
                    Batch / Section (Optional)
                  </label>
                  <input
                    {...form.register("batchLabel")}
                    placeholder="e.g. Morning Batch A"
                    className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                  />
                </div>

                <div>
                  <label className="block text-xs font-semibold mb-1 text-slate-700 dark:text-slate-300">
                    Classroom Engine
                  </label>
                  <select
                    {...form.register("provider")}
                    className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                  >
                    <option value="JITSI_MEET">
                      Jitsi Meet (Saampark Custom Domain)
                    </option>
                    <option value="YOUTUBE_LIVE">YouTube Live Broadcast</option>
                    <option value="HMS_100MS">100ms (If Configured)</option>
                  </select>
                </div>

                {form.watch("provider") === "YOUTUBE_LIVE" && (
                  <div className="md:col-span-2">
                    <label className="block text-xs font-semibold mb-1 text-slate-700 dark:text-slate-300">
                      YouTube Live URL or Video ID
                    </label>
                    <input
                      {...form.register("youtubeLiveUrlOrId")}
                      placeholder="https://youtube.com/watch?v=..."
                      className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                    />
                  </div>
                )}

                <div className="md:col-span-2">
                  <label className="block text-xs font-semibold mb-1 text-slate-700 dark:text-slate-300">
                    Agenda / Notes (Optional)
                  </label>
                  <textarea
                    rows={2}
                    {...form.register("description")}
                    className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                  />
                </div>

                <div className="md:col-span-2 flex items-center justify-between">
                  <label className="inline-flex items-center gap-2 text-xs text-slate-700 dark:text-slate-300">
                    <input
                      type="checkbox"
                      {...form.register("recordingEnabled")}
                    />
                    Enable Recording
                  </label>
                  <button
                    type="submit"
                    disabled={createMutation.isPending}
                    className="px-4 py-2 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-sm font-semibold cursor-pointer disabled:opacity-50"
                  >
                    {createMutation.isPending
                      ? "Scheduling..."
                      : "Create Live Session"}
                  </button>
                </div>
              </form>
            ) : teacherTab === "recordings" ? (
              <div className="space-y-3">
                <div className="flex items-center justify-between gap-2">
                  <p className="text-xs text-slate-500">
                    Manage uploaded server recordings and YouTube lectures.
                  </p>
                  <a
                    href={
                      role === "ADMIN"
                        ? "/admin/recorded-classes"
                        : "/teacher/recorded-classes"
                    }
                    className="px-3 py-1.5 rounded-lg text-xs font-bold bg-emerald-600 hover:bg-emerald-500 text-white inline-flex items-center gap-1.5"
                  >
                    <Upload className="w-3.5 h-3.5" /> Upload / Manage All
                  </a>
                </div>
                {recordings.length === 0 ? (
                  <div className="rounded-xl border border-dashed border-slate-300 dark:border-slate-800 p-8 text-center text-sm text-slate-500">
                    No recordings linked yet.
                  </div>
                ) : (
                  recordings.map((rec) => (
                    <div
                      key={rec.id}
                      className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4 flex items-center justify-between gap-3"
                    >
                      <div className="flex items-center gap-3">
                        <Film className="w-5 h-5 text-cyan-500" />
                        <div>
                          <div className="font-semibold text-sm text-slate-900 dark:text-white">
                            {rec.title}
                          </div>
                          <div className="text-xs text-slate-500">
                            {rec.courseCode} ·{" "}
                            {rec.provider === "LOCAL_VPS" ? "Server" : "YouTube"} ·{" "}
                            {rec.status} · {Math.round(rec.durationSeconds / 60)} min
                          </div>
                        </div>
                      </div>
                      <div className="flex items-center gap-2">
                        {rec.provider === "LOCAL_VPS" && rec.canDownload !== false && (
                          <a
                            href={liveLearningService.getRecordingDownloadUrl(rec.id)}
                            download
                            className="px-3 py-1.5 rounded-lg text-xs font-semibold bg-emerald-600/15 text-emerald-500 hover:bg-emerald-600 hover:text-white inline-flex items-center gap-1 transition"
                          >
                            <Download className="w-3.5 h-3.5" /> Download
                          </a>
                        )}
                        <a
                          href={
                            role === "ADMIN"
                              ? "/admin/recorded-classes"
                              : "/teacher/recorded-classes"
                          }
                          className="px-3 py-1.5 rounded-lg text-xs font-semibold bg-slate-100 dark:bg-slate-800 text-slate-800 dark:text-slate-200 inline-flex items-center gap-1"
                        >
                          <PlayCircle className="w-3.5 h-3.5" /> Manage
                        </a>
                      </div>
                    </div>
                  ))
                )}
              </div>
            ) : (
              <div className="space-y-3">
                {isLoading ? (
                  <div className="text-sm text-slate-500 py-8 text-center">
                    Loading sessions...
                  </div>
                ) : (teacherTab === "overview"
                    ? [...liveNow, ...upcoming]
                    : teacherTab === "schedule"
                      ? upcoming
                      : teacherTab === "live"
                        ? liveNow
                        : history
                  ).length === 0 ? (
                  <div className="rounded-xl border border-dashed border-slate-300 dark:border-slate-800 p-8 text-center text-sm text-slate-500">
                    No sessions in this view.
                  </div>
                ) : (
                  (teacherTab === "overview"
                    ? [...liveNow, ...upcoming]
                    : teacherTab === "schedule"
                      ? upcoming
                      : teacherTab === "live"
                        ? liveNow
                        : history
                  ).map(renderSessionRow)
                )}
              </div>
            )}

            {/* Participant Log Drawer */}
            {selectedParticipantsClassId && (
              <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/80 p-4 space-y-3">
                <div className="flex items-center justify-between">
                  <h4 className="text-sm font-semibold text-slate-900 dark:text-white">
                    Session Join Logs ({participants.length})
                  </h4>
                  <button
                    type="button"
                    onClick={() => setSelectedParticipantsClassId("")}
                    className="text-xs text-slate-500 hover:text-slate-800 cursor-pointer"
                  >
                    Close
                  </button>
                </div>
                {participants.length === 0 ? (
                  <p className="text-xs text-slate-500">
                    No participants have joined yet.
                  </p>
                ) : (
                  <div className="overflow-x-auto">
                    <table className="w-full text-xs text-left">
                      <thead className="text-slate-500 border-b border-slate-200 dark:border-slate-800">
                        <tr>
                          <th className="py-2">Name</th>
                          <th className="py-2">Role</th>
                          <th className="py-2">Joined</th>
                          <th className="py-2">Duration</th>
                        </tr>
                      </thead>
                      <tbody className="divide-y divide-slate-200 dark:divide-slate-800">
                        {participants.map((p) => (
                          <tr key={p.id}>
                            <td className="py-2 font-medium text-slate-900 dark:text-white">
                              {p.fullName}
                            </td>
                            <td className="py-2 text-slate-500">
                              {p.participantRole}
                            </td>
                            <td className="py-2 text-slate-500">
                              {formatIstDateTime(p.joinedAt)}
                            </td>
                            <td className="py-2 text-slate-500">
                              {Math.round((p.durationSeconds || 0) / 60)} min
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                )}
              </div>
            )}
          </div>
        )}

        {/* Edit / Reschedule Modal */}
        {editingClass && (
          <div className="fixed inset-0 z-50 bg-black/60 flex items-center justify-center p-4">
            <div className="w-full max-w-lg rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 p-5 space-y-4">
              <div className="flex items-center justify-between">
                <h3 className="font-bold text-slate-900 dark:text-white">
                  Edit / Reschedule Class
                </h3>
                <button
                  type="button"
                  onClick={() => setEditingClass(null)}
                  className="cursor-pointer text-slate-500"
                >
                  <X className="w-4 h-4" />
                </button>
              </div>
              <form onSubmit={handleEditSubmit} className="space-y-3">
                <div>
                  <label className="block text-xs font-semibold mb-1">
                    Title
                  </label>
                  <input
                    {...editForm.register("title")}
                    className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                  />
                </div>
                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="block text-xs font-semibold mb-1">
                      Start (IST)
                    </label>
                    <input
                      type="datetime-local"
                      {...editForm.register("scheduledStartAt")}
                      className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                    />
                  </div>
                  <div>
                    <label className="block text-xs font-semibold mb-1">
                      End (IST)
                    </label>
                    <input
                      type="datetime-local"
                      {...editForm.register("scheduledEndAt")}
                      className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                    />
                  </div>
                </div>
                <div>
                  <label className="block text-xs font-semibold mb-1">
                    Batch Label
                  </label>
                  <input
                    {...editForm.register("batchLabel")}
                    className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                  />
                </div>
                <div className="flex justify-end gap-2 pt-2">
                  <button
                    type="button"
                    onClick={() => setEditingClass(null)}
                    className="px-3.5 py-2 rounded-lg border border-slate-300 dark:border-slate-700 text-xs font-semibold cursor-pointer"
                  >
                    Cancel
                  </button>
                  <button
                    type="submit"
                    disabled={updateMutation.isPending}
                    className="px-4 py-2 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-xs font-semibold cursor-pointer"
                  >
                    {updateMutation.isPending ? "Saving..." : "Save Changes"}
                  </button>
                </div>
              </form>
            </div>
          </div>
        )}
      </div>
    </RolePanelShell>
  );
}
