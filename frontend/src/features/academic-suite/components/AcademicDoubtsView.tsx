"use client";

import React, { useState } from "react";
import { RolePanelShell } from "@/features/dashboards/components/RolePanelShell";
import { useCoursesListQuery } from "@/features/courses/hooks/courses.hook";
import {
  useCreateDoubtMutation,
  useDoubtsQuery,
  useDoubtStatsQuery,
  useReplyToDoubtMutation,
  useSubjectsQuery,
  useUpdateDoubtMutation,
} from "../hooks/academic-suite.hook";
import { AcademicDoubtStatus } from "../types/academic-suite.types";
import { HelpCircle, Plus, Send, CheckCircle2, Clock, X } from "lucide-react";

const STATUS_TABS: Array<{ value: string; label: string }> = [
  { value: "", label: "All" },
  { value: "PENDING", label: "Pending" },
  { value: "ASSIGNED", label: "Assigned" },
  { value: "IN_PROGRESS", label: "In Progress" },
  { value: "ANSWERED", label: "Answered" },
  { value: "RESOLVED", label: "Resolved" },
];

export function AcademicDoubtsView({
  role,
}: {
  role: "STUDENT" | "TEACHER" | "ADMIN";
}) {
  const [statusFilter, setStatusFilter] = useState("");
  const [courseFilter, setCourseFilter] = useState("");
  const [selectedDoubtId, setSelectedDoubtId] = useState("");
  const [replyText, setReplyText] = useState("");
  const [showAskModal, setShowAskModal] = useState(false);

  const [newCourseId, setNewCourseId] = useState("");
  const [newSubjectId, setNewSubjectId] = useState("");
  const [newTitle, setNewTitle] = useState("");
  const [newDescription, setNewDescription] = useState("");
  const [newPriority, setNewPriority] = useState<
    "LOW" | "NORMAL" | "HIGH" | "URGENT"
  >("NORMAL");

  const { data: coursesData } = useCoursesListQuery();
  const courses = Array.isArray(coursesData)
    ? coursesData
    : (coursesData?.items ?? []);
  const { data: subjects = [] } = useSubjectsQuery(
    newCourseId ? { courseId: newCourseId } : undefined,
  );
  const { data: doubts = [], isLoading } = useDoubtsQuery({
    status: statusFilter || undefined,
    courseId: courseFilter || undefined,
  });
  const { data: stats } = useDoubtStatsQuery();

  const createMut = useCreateDoubtMutation();
  const replyMut = useReplyToDoubtMutation();
  const updateMut = useUpdateDoubtMutation();

  const selectedDoubt =
    doubts.find((d) => d.id === selectedDoubtId) || doubts[0] || null;

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!newCourseId || !newTitle.trim() || !newDescription.trim()) return;
    const created = await createMut.mutateAsync({
      courseId: newCourseId,
      subjectId: newSubjectId || null,
      title: newTitle.trim(),
      description: newDescription.trim(),
      priority: newPriority,
    });
    setSelectedDoubtId(created.id);
    setNewTitle("");
    setNewDescription("");
    setShowAskModal(false);
  };

  const handleReply = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedDoubt || !replyText.trim()) return;
    await replyMut.mutateAsync({
      doubtId: selectedDoubt.id,
      body: replyText.trim(),
    });
    setReplyText("");
  };

  return (
    <RolePanelShell
      role={role}
      activeKey="doubts"
      title={
        role === "STUDENT"
          ? "Teacher Doubt Solving"
          : "Live Doubt Solving Queue"
      }
    >
      <div className="space-y-5">
        {/* Stats KPI Row */}
        {stats && (
          <div className="grid grid-cols-2 sm:grid-cols-5 gap-3">
            {[
              { label: "Pending", value: stats.pending, icon: Clock },
              { label: "Assigned", value: stats.assigned, icon: HelpCircle },
              {
                label: "In Progress",
                value: stats.inProgress,
                icon: HelpCircle,
              },
              { label: "Answered", value: stats.answered, icon: Send },
              { label: "Resolved", value: stats.resolved, icon: CheckCircle2 },
            ].map((k) => (
              <div
                key={k.label}
                className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-3.5"
              >
                <div className="flex items-center justify-between text-xs text-slate-500">
                  <span>{k.label}</span>
                  <k.icon className="w-3.5 h-3.5 text-cyan-500" />
                </div>
                <div className="text-xl font-bold mt-1 text-slate-900 dark:text-white">
                  {k.value}
                </div>
              </div>
            ))}
          </div>
        )}

        {/* Filter & Action Bar */}
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div className="flex flex-wrap items-center gap-1.5">
            {STATUS_TABS.map((t) => (
              <button
                key={t.value}
                type="button"
                onClick={() => setStatusFilter(t.value)}
                className={`px-3 py-1.5 rounded-lg text-xs font-semibold cursor-pointer ${
                  statusFilter === t.value
                    ? "bg-cyan-600 text-white"
                    : "bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300"
                }`}
              >
                {t.label}
              </button>
            ))}
            <select
              value={courseFilter}
              onChange={(e) => setCourseFilter(e.target.value)}
              className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-2.5 py-1.5 text-xs"
            >
              <option value="">All Courses</option>
              {courses.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.code}
                </option>
              ))}
            </select>
          </div>

          {role === "STUDENT" && (
            <button
              type="button"
              onClick={() => setShowAskModal(true)}
              className="px-3.5 py-2 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-xs font-semibold inline-flex items-center gap-1.5 cursor-pointer"
            >
              <Plus className="w-4 h-4" /> Ask a Doubt
            </button>
          )}
        </div>

        {/* Split Queue + Thread Workspace */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-4 min-h-[520px]">
          <div className="lg:col-span-5 rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-3 space-y-2 overflow-y-auto max-h-[600px]">
            {isLoading ? (
              <div className="text-xs text-slate-500 p-4 text-center">
                Loading doubts...
              </div>
            ) : doubts.length === 0 ? (
              <div className="text-xs text-slate-500 p-6 text-center">
                No doubts in queue.
              </div>
            ) : (
              doubts.map((d) => (
                <button
                  key={d.id}
                  type="button"
                  onClick={() => setSelectedDoubtId(d.id)}
                  className={`w-full text-left rounded-lg border p-3 space-y-1 cursor-pointer ${
                    selectedDoubt?.id === d.id
                      ? "border-cyan-500 bg-cyan-500/10"
                      : "border-slate-200 dark:border-slate-800 hover:bg-slate-50 dark:hover:bg-slate-800/60"
                  }`}
                >
                  <div className="flex items-center justify-between gap-2 text-[11px]">
                    <span className="font-mono text-cyan-600 dark:text-cyan-400">
                      {d.courseCode}
                    </span>
                    <span className="px-2 py-0.5 rounded bg-slate-100 dark:bg-slate-800 font-semibold">
                      {d.status}
                    </span>
                  </div>
                  <div className="font-semibold text-xs text-slate-900 dark:text-white line-clamp-1">
                    {d.title}
                  </div>
                  <div className="text-[11px] text-slate-500">
                    {d.studentName} · {d.messages.length} replies
                  </div>
                </button>
              ))
            )}
          </div>

          <div className="lg:col-span-7 rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 flex flex-col">
            {!selectedDoubt ? (
              <div className="flex-1 flex items-center justify-center text-xs text-slate-500 p-8">
                Select a doubt to view conversation.
              </div>
            ) : (
              <>
                <div className="border-b border-slate-200 dark:border-slate-800 p-4 space-y-2">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <h3 className="font-bold text-sm text-slate-900 dark:text-white">
                      {selectedDoubt.title}
                    </h3>
                    <div className="flex items-center gap-2">
                      {role !== "STUDENT" ? (
                        <select
                          value={selectedDoubt.status}
                          onChange={(e) =>
                            void updateMut.mutateAsync({
                              doubtId: selectedDoubt.id,
                              payload: {
                                status: e.target.value as AcademicDoubtStatus,
                              },
                            })
                          }
                          className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-2.5 py-1 text-xs font-semibold"
                        >
                          <option value="PENDING">PENDING</option>
                          <option value="ASSIGNED">ASSIGNED</option>
                          <option value="IN_PROGRESS">IN_PROGRESS</option>
                          <option value="ANSWERED">ANSWERED</option>
                          <option value="RESOLVED">RESOLVED</option>
                        </select>
                      ) : (
                        selectedDoubt.status !== "RESOLVED" && (
                          <button
                            type="button"
                            onClick={() =>
                              void updateMut.mutateAsync({
                                doubtId: selectedDoubt.id,
                                payload: { status: "RESOLVED" },
                              })
                            }
                            className="px-2.5 py-1 rounded-lg bg-emerald-600 text-white text-xs font-semibold cursor-pointer"
                          >
                            Mark Resolved
                          </button>
                        )
                      )}
                    </div>
                  </div>
                  <p className="text-xs text-slate-600 dark:text-slate-300 whitespace-pre-wrap">
                    {selectedDoubt.description}
                  </p>
                </div>

                <div className="flex-1 overflow-y-auto p-4 space-y-3 max-h-[380px]">
                  {selectedDoubt.messages.map((m) => (
                    <div
                      key={m.id}
                      className="rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-950 p-3 text-xs space-y-1"
                    >
                      <div className="flex items-center justify-between text-[11px] text-slate-500">
                        <span className="font-semibold text-slate-800 dark:text-slate-200">
                          {m.senderName} ({m.senderRole})
                        </span>
                        <span>
                          {new Date(m.createdAt).toLocaleString("en-IN", {
                            timeZone: "Asia/Kolkata",
                          })}
                        </span>
                      </div>
                      <p className="text-slate-700 dark:text-slate-200 whitespace-pre-wrap">
                        {m.body}
                      </p>
                    </div>
                  ))}
                </div>

                <form
                  onSubmit={handleReply}
                  className="border-t border-slate-200 dark:border-slate-800 p-3 flex gap-2"
                >
                  <input
                    value={replyText}
                    onChange={(e) => setReplyText(e.target.value)}
                    placeholder="Write a reply..."
                    className="flex-1 rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                  />
                  <button
                    type="submit"
                    disabled={replyMut.isPending || !replyText.trim()}
                    className="px-4 py-2 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-xs font-semibold inline-flex items-center gap-1 cursor-pointer disabled:opacity-50"
                  >
                    <Send className="w-3.5 h-3.5" /> Reply
                  </button>
                </form>
              </>
            )}
          </div>
        </div>

        {/* Student Ask Doubt Modal */}
        {showAskModal && (
          <div className="fixed inset-0 z-50 bg-black/60 flex items-center justify-center p-4">
            <form
              onSubmit={handleCreate}
              className="w-full max-w-lg rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 p-5 space-y-3"
            >
              <div className="flex items-center justify-between">
                <h3 className="font-bold text-sm">Submit Academic Doubt</h3>
                <button
                  type="button"
                  onClick={() => setShowAskModal(false)}
                  className="cursor-pointer text-slate-500"
                >
                  <X className="w-4 h-4" />
                </button>
              </div>
              <div className="grid grid-cols-2 gap-2">
                <select
                  required
                  value={newCourseId}
                  onChange={(e) => {
                    setNewCourseId(e.target.value);
                    setNewSubjectId("");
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
                <select
                  value={newSubjectId}
                  onChange={(e) => setNewSubjectId(e.target.value)}
                  className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
                >
                  <option value="">Subject (Optional)</option>
                  {subjects.map((s) => (
                    <option key={s.id} value={s.id}>
                      {s.name}
                    </option>
                  ))}
                </select>
              </div>
              <input
                required
                value={newTitle}
                onChange={(e) => setNewTitle(e.target.value)}
                placeholder="Short summary of your doubt"
                className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
              />
              <textarea
                required
                rows={4}
                value={newDescription}
                onChange={(e) => setNewDescription(e.target.value)}
                placeholder="Describe the exact concept or problem..."
                className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
              />
              <div className="flex items-center justify-between">
                <select
                  value={newPriority}
                  onChange={(e) =>
                    setNewPriority(
                      e.target.value as "LOW" | "NORMAL" | "HIGH" | "URGENT",
                    )
                  }
                  className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-1.5 text-xs"
                >
                  <option value="NORMAL">Normal</option>
                  <option value="HIGH">High</option>
                  <option value="URGENT">Urgent</option>
                </select>
                <button
                  type="submit"
                  disabled={createMut.isPending}
                  className="px-4 py-2 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-xs font-semibold cursor-pointer"
                >
                  {createMut.isPending ? "Submitting..." : "Submit Doubt"}
                </button>
              </div>
            </form>
          </div>
        )}
      </div>
    </RolePanelShell>
  );
}
