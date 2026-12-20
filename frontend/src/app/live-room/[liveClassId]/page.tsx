"use client";

import React, { Suspense, useCallback, useEffect, useRef, useState } from "react";
import { useParams, useSearchParams } from "next/navigation";
import { InteractiveJitsiAndYouTubeStudioStage } from "@/features/live-learning/components/LiveClassesModernViews";
import { liveLearningService } from "@/features/live-learning/services/live-learning.service";
import { LiveRoomJoinTicket } from "@/features/live-learning/types/live-learning.types";
import { RotateCcw, Video, AlertTriangle } from "lucide-react";

function DedicatedLiveClassroomContent() {
  const params = useParams<{ liveClassId: string }>();
  const searchParams = useSearchParams();
  const liveClassId = String(params?.liveClassId || "");

  const rawRole = (searchParams?.get("role") || "STUDENT").toUpperCase();
  const role: "ADMIN" | "TEACHER" | "STUDENT" =
    rawRole === "ADMIN" || rawRole === "TEACHER" ? rawRole : "STUDENT";
  const queryCourseId = searchParams?.get("courseId") || undefined;

  const [ticket, setTicket] = useState<LiveRoomJoinTicket | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [hasLeft, setHasLeft] = useState(false);
  const [isLeaving, setIsLeaving] = useState(false);
  const joinedRef = useRef(false);

  const joinRoom = useCallback(async () => {
    if (!liveClassId) {
      setError("Invalid live classroom link.");
      setLoading(false);
      return;
    }
    setLoading(true);
    setError(null);
    setHasLeft(false);
    try {
      const issued = await liveLearningService.issueJoinToken(liveClassId);
      setTicket(issued);
    } catch (err: unknown) {
      const message =
        err instanceof Error
          ? err.message
          : typeof err === "object" && err !== null && "message" in err
            ? String((err as { message: unknown }).message)
            : "Unable to join live classroom. Please make sure you are signed in.";
      setError(message);
    } finally {
      setLoading(false);
    }
  }, [liveClassId]);

  useEffect(() => {
    if (joinedRef.current) return;
    joinedRef.current = true;
    void joinRoom();
  }, [joinRoom]);

  // Best-effort leave log when user closes the browser tab directly
  useEffect(() => {
    if (!ticket) return;
    const apiBase =
      process.env.NEXT_PUBLIC_API_BASE_URL || "http://localhost:4000/api/v1";
    const handleBeforeUnload = () => {
      try {
        void fetch(
          `${apiBase}/live-classes/${encodeURIComponent(ticket.liveClassId)}/leave`,
          {
            method: "POST",
            credentials: "include",
            keepalive: true,
          },
        );
      } catch {
        // ignore unload errors
      }
    };
    window.addEventListener("pagehide", handleBeforeUnload);
    return () => window.removeEventListener("pagehide", handleBeforeUnload);
  }, [ticket]);

  const handleLeave = useCallback(async () => {
    if (!ticket) {
      setHasLeft(true);
      return;
    }
    setIsLeaving(true);
    try {
      await liveLearningService.leaveLiveClass(ticket.liveClassId);
    } catch {
      // ignore if already recorded
    } finally {
      setIsLeaving(false);
      setTicket(null);
      setHasLeft(true);
    }
  }, [ticket]);

  if (loading) {
    return (
      <div className="min-h-screen w-screen bg-slate-950 text-white flex flex-col items-center justify-center gap-3 p-6">
        <Video className="w-8 h-8 text-cyan-400 animate-pulse" />
        <p className="text-sm font-medium text-slate-300">
          Connecting to live classroom...
        </p>
      </div>
    );
  }

  if (error) {
    return (
      <div className="min-h-screen w-screen bg-slate-950 text-white flex items-center justify-center p-6">
        <div className="max-w-md w-full rounded-2xl border border-rose-500/40 bg-slate-900 p-6 text-center space-y-4">
          <AlertTriangle className="w-8 h-8 text-rose-400 mx-auto" />
          <h1 className="text-base font-bold">Could not join live classroom</h1>
          <p className="text-xs text-slate-300">{error}</p>
          <div className="flex items-center justify-center gap-3">
            <button
              type="button"
              onClick={() => void joinRoom()}
              className="px-4 py-2 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-xs font-semibold inline-flex items-center gap-1.5 cursor-pointer"
            >
              <RotateCcw className="w-3.5 h-3.5" /> Retry Join
            </button>
            <button
              type="button"
              onClick={() => window.close()}
              className="px-4 py-2 rounded-lg bg-slate-800 hover:bg-slate-700 text-slate-200 text-xs font-semibold cursor-pointer"
            >
              Close Tab
            </button>
          </div>
        </div>
      </div>
    );
  }

  if (hasLeft || !ticket) {
    return (
      <div className="min-h-screen w-screen bg-slate-950 text-white flex items-center justify-center p-6">
        <div className="max-w-md w-full rounded-2xl border border-slate-800 bg-slate-900 p-6 text-center space-y-4">
          <Video className="w-8 h-8 text-emerald-400 mx-auto" />
          <h1 className="text-base font-bold">You left the live classroom</h1>
          <p className="text-xs text-slate-400">
            Your participation duration has been recorded. You can rejoin
            anytime while the session is live.
          </p>
          <div className="flex items-center justify-center gap-3">
            <button
              type="button"
              onClick={() => void joinRoom()}
              className="px-4 py-2 rounded-lg bg-emerald-600 hover:bg-emerald-500 text-white text-xs font-semibold inline-flex items-center gap-1.5 cursor-pointer"
            >
              <RotateCcw className="w-3.5 h-3.5" /> Rejoin Classroom
            </button>
            <button
              type="button"
              onClick={() => window.close()}
              className="px-4 py-2 rounded-lg bg-slate-800 hover:bg-slate-700 text-slate-200 text-xs font-semibold cursor-pointer"
            >
              Close Tab
            </button>
          </div>
        </div>
      </div>
    );
  }

  return (
    <InteractiveJitsiAndYouTubeStudioStage
      ticket={ticket}
      role={role}
      courseId={queryCourseId || ticket.courseId}
      onLeave={() => void handleLeave()}
      isLeaving={isLeaving}
      fullScreenLayout
    />
  );
}

export default function DedicatedLiveClassroomPage() {
  return (
    <Suspense
      fallback={
        <div className="min-h-screen w-screen bg-slate-950 text-white flex flex-col items-center justify-center gap-3 p-6">
          <Video className="w-8 h-8 text-cyan-400 animate-pulse" />
          <p className="text-sm font-medium text-slate-300">
            Loading live classroom...
          </p>
        </div>
      }
    >
      <DedicatedLiveClassroomContent />
    </Suspense>
  );
}
