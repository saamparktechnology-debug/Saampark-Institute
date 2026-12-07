"use client";

import React, { useState } from "react";
import { RolePanelShell } from "@/features/dashboards/components/RolePanelShell";
import { useCoursesListQuery } from "@/features/courses/hooks/courses.hook";
import {
  useMarkAllNotificationsReadMutation,
  useMarkNotificationReadMutation,
  useNotificationsQuery,
} from "@/features/operations/hooks/operations.hook";
import {
  useAnnouncementsQuery,
  useCreateAnnouncementMutation,
  useDeleteAnnouncementMutation,
  useDismissNotificationMutation,
  useSubjectsQuery,
} from "../hooks/academic-suite.hook";
import { Bell, CheckCheck, Megaphone, Plus, Trash2, X } from "lucide-react";

const NOTIFICATION_CATEGORIES = [
  "ALL",
  "LIVE_CLASSES",
  "ASSIGNMENTS",
  "EXAMS",
  "MATERIALS",
  "DOUBTS",
  "ANNOUNCEMENTS",
  "ATTENDANCE",
  "PAYMENTS",
  "GENERAL",
];

export function NotificationsAndAnnouncementsView({
  role,
}: {
  role: "ADMIN" | "TEACHER" | "STUDENT" | "SUPPORT";
}) {
  const [tab, setTab] = useState<"notifications" | "announcements">(
    "notifications",
  );
  const [category, setCategory] = useState("ALL");
  const [unreadOnly, setUnreadOnly] = useState(false);
  const [showPublishModal, setShowPublishModal] = useState(false);

  const [annTitle, setAnnTitle] = useState("");
  const [annBody, setAnnBody] = useState("");
  const [annScope, setAnnScope] = useState<
    "GENERAL" | "COURSE" | "BATCH" | "SUBJECT"
  >(role === "TEACHER" ? "COURSE" : "GENERAL");
  const [annCourseId, setAnnCourseId] = useState("");
  const [annSubjectId, setAnnSubjectId] = useState("");
  const [annBatchLabel, setAnnBatchLabel] = useState("");
  const [annPriority, setAnnPriority] = useState<
    "LOW" | "NORMAL" | "HIGH" | "URGENT"
  >("NORMAL");

  const { data: notifData, isLoading: loadingNotifs } = useNotificationsQuery();
  const { data: announcements = [], isLoading: loadingAnn } =
    useAnnouncementsQuery();
  const { data: coursesData } = useCoursesListQuery();
  const courses = Array.isArray(coursesData)
    ? coursesData
    : (coursesData?.items ?? []);
  const { data: subjects = [] } = useSubjectsQuery(
    annCourseId ? { courseId: annCourseId } : undefined,
  );

  const markReadMut = useMarkNotificationReadMutation();
  const markAllReadMut = useMarkAllNotificationsReadMutation();
  const dismissMut = useDismissNotificationMutation();
  const createAnnMut = useCreateAnnouncementMutation();
  const deleteAnnMut = useDeleteAnnouncementMutation();

  const rawItems = (notifData?.items || []) as Array<{
    id: string;
    title: string;
    body: string;
    type: string;
    category?: string;
    priority?: string;
    readAt: string | null;
    sentAt: string;
  }>;

  const filteredNotifs = rawItems.filter((n) => {
    if (unreadOnly && n.readAt) return false;
    const cat = (n.category || "GENERAL").toUpperCase();
    if (category !== "ALL" && cat !== category) return false;
    return true;
  });

  const handlePublishAnnouncement = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!annTitle.trim() || !annBody.trim()) return;
    await createAnnMut.mutateAsync({
      title: annTitle.trim(),
      body: annBody.trim(),
      scope: annScope,
      courseId: annCourseId || null,
      subjectId: annSubjectId || null,
      batchLabel: annBatchLabel.trim() || null,
      priority: annPriority,
    });
    setAnnTitle("");
    setAnnBody("");
    setAnnBatchLabel("");
    setShowPublishModal(false);
  };

  return (
    <RolePanelShell
      role={role}
      activeKey="notifications"
      title="Notifications & Announcements"
    >
      <div className="space-y-5">
        {/* Top Bar */}
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-200 dark:border-slate-800 pb-3">
          <div className="flex gap-2">
            <button
              type="button"
              onClick={() => setTab("notifications")}
              className={`px-3.5 py-2 rounded-lg text-xs font-semibold inline-flex items-center gap-1.5 cursor-pointer ${
                tab === "notifications"
                  ? "bg-cyan-600 text-white"
                  : "bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300"
              }`}
            >
              <Bell className="w-3.5 h-3.5" /> Notifications (
              {notifData?.unreadCount ?? 0} unread)
            </button>
            <button
              type="button"
              onClick={() => setTab("announcements")}
              className={`px-3.5 py-2 rounded-lg text-xs font-semibold inline-flex items-center gap-1.5 cursor-pointer ${
                tab === "announcements"
                  ? "bg-cyan-600 text-white"
                  : "bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300"
              }`}
            >
              <Megaphone className="w-3.5 h-3.5" /> Announcements (
              {announcements.length})
            </button>
          </div>

          <div className="flex items-center gap-2">
            {tab === "notifications" && (notifData?.unreadCount ?? 0) > 0 && (
              <button
                type="button"
                onClick={() => void markAllReadMut.mutateAsync()}
                className="px-3 py-1.5 rounded-lg border border-slate-300 dark:border-slate-700 text-xs font-semibold inline-flex items-center gap-1.5 cursor-pointer"
              >
                <CheckCheck className="w-3.5 h-3.5" /> Mark All Read
              </button>
            )}
            {role !== "STUDENT" && (
              <button
                type="button"
                onClick={() => setShowPublishModal(true)}
                className="px-3.5 py-2 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-xs font-semibold inline-flex items-center gap-1.5 cursor-pointer"
              >
                <Plus className="w-3.5 h-3.5" /> Publish Announcement
              </button>
            )}
          </div>
        </div>

        {tab === "notifications" ? (
          <div className="space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div className="flex flex-wrap gap-1.5">
                {NOTIFICATION_CATEGORIES.map((cat) => (
                  <button
                    key={cat}
                    type="button"
                    onClick={() => setCategory(cat)}
                    className={`px-2.5 py-1 rounded-full text-[11px] font-semibold cursor-pointer ${
                      category === cat
                        ? "bg-cyan-600 text-white"
                        : "bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300"
                    }`}
                  >
                    {cat.replace(/_/g, " ")}
                  </button>
                ))}
              </div>
              <label className="inline-flex items-center gap-1.5 text-xs text-slate-600 dark:text-slate-300 cursor-pointer">
                <input
                  type="checkbox"
                  checked={unreadOnly}
                  onChange={(e) => setUnreadOnly(e.target.checked)}
                />
                Unread only
              </label>
            </div>

            {loadingNotifs ? (
              <div className="py-8 text-center text-sm text-slate-500">
                Loading notifications...
              </div>
            ) : filteredNotifs.length === 0 ? (
              <div className="rounded-xl border border-dashed border-slate-300 dark:border-slate-800 p-8 text-center text-sm text-slate-500">
                No notifications found.
              </div>
            ) : (
              <div className="space-y-2.5">
                {filteredNotifs.map((n) => (
                  <div
                    key={n.id}
                    className={`rounded-xl border p-4 flex items-start justify-between gap-3 ${
                      n.readAt
                        ? "border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/50"
                        : "border-cyan-500/40 bg-cyan-500/5"
                    }`}
                  >
                    <div className="space-y-1">
                      <div className="flex flex-wrap items-center gap-2 text-[11px]">
                        <span className="px-2 py-0.5 rounded bg-slate-100 dark:bg-slate-800 font-semibold text-slate-700 dark:text-slate-300">
                          {(n.category || "GENERAL").replace(/_/g, " ")}
                        </span>
                        <span className="text-slate-500">
                          {new Date(n.sentAt).toLocaleString("en-IN", {
                            timeZone: "Asia/Kolkata",
                          })}
                        </span>
                      </div>
                      <div className="font-semibold text-sm text-slate-900 dark:text-white">
                        {n.title}
                      </div>
                      <p className="text-xs text-slate-600 dark:text-slate-400">
                        {n.body}
                      </p>
                    </div>
                    <div className="flex items-center gap-1.5 shrink-0">
                      {!n.readAt && (
                        <button
                          type="button"
                          onClick={() => void markReadMut.mutateAsync(n.id)}
                          className="px-2.5 py-1 rounded-lg bg-cyan-600 text-white text-[11px] font-semibold cursor-pointer"
                        >
                          Mark Read
                        </button>
                      )}
                      <button
                        type="button"
                        onClick={() => void dismissMut.mutateAsync(n.id)}
                        className="p-1.5 rounded-lg text-slate-400 hover:text-rose-500 cursor-pointer"
                        title="Dismiss"
                      >
                        <X className="w-3.5 h-3.5" />
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        ) : (
          <div className="space-y-3">
            {loadingAnn ? (
              <div className="py-8 text-center text-sm text-slate-500">
                Loading announcements...
              </div>
            ) : announcements.length === 0 ? (
              <div className="rounded-xl border border-dashed border-slate-300 dark:border-slate-800 p-8 text-center text-sm text-slate-500">
                No announcements published yet.
              </div>
            ) : (
              announcements.map((a) => (
                <div
                  key={a.id}
                  className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4 space-y-2"
                >
                  <div className="flex items-start justify-between gap-2">
                    <div className="flex flex-wrap items-center gap-2 text-[11px]">
                      <span className="px-2 py-0.5 rounded bg-indigo-500/15 text-indigo-600 dark:text-indigo-300 font-bold">
                        {a.scope}
                      </span>
                      {a.courseCode && (
                        <span className="font-mono text-slate-500">
                          {a.courseCode}
                        </span>
                      )}
                      {a.batchLabel && (
                        <span className="text-slate-500">· {a.batchLabel}</span>
                      )}
                      <span
                        className={`px-2 py-0.5 rounded font-semibold ${
                          a.priority === "URGENT" || a.priority === "HIGH"
                            ? "bg-rose-500/15 text-rose-600 dark:text-rose-400"
                            : "bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300"
                        }`}
                      >
                        {a.priority}
                      </span>
                    </div>
                    {role !== "STUDENT" && (
                      <button
                        type="button"
                        onClick={() => void deleteAnnMut.mutateAsync(a.id)}
                        className="p-1 text-slate-400 hover:text-rose-500 cursor-pointer"
                        title="Delete"
                      >
                        <Trash2 className="w-3.5 h-3.5" />
                      </button>
                    )}
                  </div>
                  <h3 className="font-bold text-sm text-slate-900 dark:text-white">
                    {a.title}
                  </h3>
                  <p className="text-xs text-slate-600 dark:text-slate-300 whitespace-pre-wrap">
                    {a.body}
                  </p>
                  <div className="text-[11px] text-slate-500">
                    Posted by {a.createdByName} ·{" "}
                    {new Date(a.publishAt).toLocaleString("en-IN", {
                      timeZone: "Asia/Kolkata",
                    })}
                  </div>
                </div>
              ))
            )}
          </div>
        )}

        {/* Publish Announcement Modal */}
        {showPublishModal && (
          <div className="fixed inset-0 z-50 bg-black/60 flex items-center justify-center p-4">
            <form
              onSubmit={handlePublishAnnouncement}
              className="w-full max-w-lg rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 p-5 space-y-3"
            >
              <div className="flex items-center justify-between">
                <h3 className="font-bold text-sm text-slate-900 dark:text-white">
                  Publish Announcement
                </h3>
                <button
                  type="button"
                  onClick={() => setShowPublishModal(false)}
                  className="cursor-pointer text-slate-500"
                >
                  <X className="w-4 h-4" />
                </button>
              </div>
              <input
                required
                value={annTitle}
                onChange={(e) => setAnnTitle(e.target.value)}
                placeholder="Announcement Title"
                className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
              />
              <div className="grid grid-cols-2 gap-2">
                <select
                  value={annScope}
                  onChange={(e) =>
                    setAnnScope(
                      e.target.value as
                        | "GENERAL"
                        | "COURSE"
                        | "BATCH"
                        | "SUBJECT",
                    )
                  }
                  className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                >
                  {role !== "TEACHER" && (
                    <option value="GENERAL">Institute-Wide</option>
                  )}
                  <option value="COURSE">Course</option>
                  <option value="BATCH">Batch</option>
                  <option value="SUBJECT">Subject</option>
                </select>
                <select
                  value={annPriority}
                  onChange={(e) =>
                    setAnnPriority(
                      e.target.value as "LOW" | "NORMAL" | "HIGH" | "URGENT",
                    )
                  }
                  className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                >
                  <option value="NORMAL">Normal Priority</option>
                  <option value="HIGH">High Priority</option>
                  <option value="URGENT">Urgent</option>
                  <option value="LOW">Low</option>
                </select>
              </div>
              {annScope !== "GENERAL" && (
                <div className="grid grid-cols-2 gap-2">
                  <select
                    value={annCourseId}
                    onChange={(e) => {
                      setAnnCourseId(e.target.value);
                      setAnnSubjectId("");
                    }}
                    className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                  >
                    <option value="">Select Course...</option>
                    {courses.map((c) => (
                      <option key={c.id} value={c.id}>
                        {c.code} — {c.title}
                      </option>
                    ))}
                  </select>
                  {annScope === "SUBJECT" ? (
                    <select
                      value={annSubjectId}
                      onChange={(e) => setAnnSubjectId(e.target.value)}
                      className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                    >
                      <option value="">Select Subject...</option>
                      {subjects.map((s) => (
                        <option key={s.id} value={s.id}>
                          {s.name}
                        </option>
                      ))}
                    </select>
                  ) : (
                    <input
                      value={annBatchLabel}
                      onChange={(e) => setAnnBatchLabel(e.target.value)}
                      placeholder="Batch Label (Optional)"
                      className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                    />
                  )}
                </div>
              )}
              <textarea
                required
                rows={4}
                value={annBody}
                onChange={(e) => setAnnBody(e.target.value)}
                placeholder="Write announcement message..."
                className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
              />
              <div className="flex justify-end gap-2">
                <button
                  type="button"
                  onClick={() => setShowPublishModal(false)}
                  className="px-3.5 py-2 rounded-lg border border-slate-300 dark:border-slate-700 text-xs font-semibold cursor-pointer"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={createAnnMut.isPending}
                  className="px-4 py-2 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-xs font-semibold cursor-pointer"
                >
                  {createAnnMut.isPending ? "Publishing..." : "Publish"}
                </button>
              </div>
            </form>
          </div>
        )}
      </div>
    </RolePanelShell>
  );
}
