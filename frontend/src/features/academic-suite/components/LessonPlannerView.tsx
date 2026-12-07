"use client";

import React, { useMemo, useState } from "react";
import { RolePanelShell } from "@/features/dashboards/components/RolePanelShell";
import { useCoursesListQuery } from "@/features/courses/hooks/courses.hook";
import {
  useChaptersQuery,
  useCreateLessonPlanMutation,
  useDeleteLessonPlanMutation,
  useLessonPlansQuery,
  useSubjectsQuery,
  useUpdateLessonPlanMutation,
} from "../hooks/academic-suite.hook";
import { LessonPlanStatus } from "../types/academic-suite.types";
import { BookOpen, Calendar, Clock, Plus, Trash2, X } from "lucide-react";

const PLAN_STATUSES: LessonPlanStatus[] = [
  "DRAFT",
  "PLANNED",
  "IN_PROGRESS",
  "COMPLETED",
  "ARCHIVED",
];

export function LessonPlannerView({
  role = "TEACHER",
}: {
  role?: "TEACHER" | "ADMIN";
}) {
  const [viewMode, setViewMode] = useState<
    "all" | "upcoming" | "by_course" | "by_status"
  >("all");
  const [courseFilter, setCourseFilter] = useState("");
  const [statusFilter, setStatusFilter] = useState("");
  const [showCreate, setShowCreate] = useState(false);

  const [courseId, setCourseId] = useState("");
  const [subjectId, setSubjectId] = useState("");
  const [chapterId, setChapterId] = useState("");
  const [title, setTitle] = useState("");
  const [objectives, setObjectives] = useState("");
  const [materialsNotes, setMaterialsNotes] = useState("");
  const [homeworkNotes, setHomeworkNotes] = useState("");
  const [scheduledDate, setScheduledDate] = useState("");
  const [durationMinutes, setDurationMinutes] = useState(60);
  const [status, setStatus] = useState<LessonPlanStatus>("PLANNED");

  const { data: coursesData } = useCoursesListQuery();
  const courses = Array.isArray(coursesData)
    ? coursesData
    : (coursesData?.items ?? []);
  const { data: subjects = [] } = useSubjectsQuery(
    courseId ? { courseId } : undefined,
  );
  const { data: chapters = [] } = useChaptersQuery(subjectId);
  const { data: plans = [], isLoading } = useLessonPlansQuery({
    courseId: courseFilter || undefined,
    status: statusFilter || undefined,
  });

  const createMut = useCreateLessonPlanMutation();
  const updateMut = useUpdateLessonPlanMutation();
  const deleteMut = useDeleteLessonPlanMutation();

  const displayedPlans = useMemo(() => {
    if (viewMode === "upcoming") {
      const now = Date.now();
      return plans
        .filter(
          (p) => p.scheduledDate && new Date(p.scheduledDate).getTime() >= now,
        )
        .sort(
          (a, b) =>
            new Date(a.scheduledDate || 0).getTime() -
            new Date(b.scheduledDate || 0).getTime(),
        );
    }
    return plans;
  }, [plans, viewMode]);

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!courseId || !title.trim()) return;
    await createMut.mutateAsync({
      courseId,
      subjectId: subjectId || null,
      chapterId: chapterId || null,
      title: title.trim(),
      objectives: objectives.trim() || undefined,
      materialsNotes: materialsNotes.trim() || undefined,
      homeworkNotes: homeworkNotes.trim() || undefined,
      scheduledDate: scheduledDate
        ? new Date(scheduledDate).toISOString()
        : null,
      durationMinutes: Number(durationMinutes) || 60,
      status,
    });
    setTitle("");
    setObjectives("");
    setMaterialsNotes("");
    setHomeworkNotes("");
    setScheduledDate("");
    setShowCreate(false);
  };

  return (
    <RolePanelShell
      role={role}
      activeKey="lesson-planner"
      title="Lesson Planner"
    >
      <div className="space-y-5">
        {/* Top Controls */}
        <div className="flex flex-wrap items-center justify-between gap-2">
          <div className="flex flex-wrap items-center gap-1.5">
            {(
              [
                { id: "all", label: "All Plans" },
                { id: "upcoming", label: "Upcoming" },
                { id: "by_course", label: "By Course" },
                { id: "by_status", label: "By Status" },
              ] as const
            ).map((v) => (
              <button
                key={v.id}
                type="button"
                onClick={() => setViewMode(v.id)}
                className={`px-3 py-1.5 rounded-lg text-xs font-semibold cursor-pointer ${
                  viewMode === v.id
                    ? "bg-cyan-600 text-white"
                    : "bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300"
                }`}
              >
                {v.label}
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

            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-2.5 py-1.5 text-xs"
            >
              <option value="">All Statuses</option>
              {PLAN_STATUSES.map((st) => (
                <option key={st} value={st}>
                  {st.replace(/_/g, " ")}
                </option>
              ))}
            </select>
          </div>

          <button
            type="button"
            onClick={() => setShowCreate(true)}
            className="px-3.5 py-2 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-xs font-semibold inline-flex items-center gap-1.5 cursor-pointer"
          >
            <Plus className="w-4 h-4" /> New Lesson Plan
          </button>
        </div>

        {/* Plans List */}
        {isLoading ? (
          <div className="py-10 text-center text-sm text-slate-500">
            Loading lesson plans...
          </div>
        ) : displayedPlans.length === 0 ? (
          <div className="rounded-xl border border-dashed border-slate-300 dark:border-slate-800 p-10 text-center text-sm text-slate-500">
            No lesson plans found.
          </div>
        ) : (
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            {displayedPlans.map((p) => (
              <div
                key={p.id}
                className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4 space-y-2.5"
              >
                <div className="flex items-start justify-between gap-2">
                  <div className="space-y-1">
                    <div className="flex flex-wrap items-center gap-1.5 text-[11px]">
                      <span className="font-mono text-cyan-600 dark:text-cyan-400">
                        {p.courseCode}
                      </span>
                      {p.subjectName && (
                        <span className="text-slate-500">
                          · {p.subjectName}
                        </span>
                      )}
                      {p.chapterTitle && (
                        <span className="text-slate-500">
                          · {p.chapterTitle}
                        </span>
                      )}
                    </div>
                    <h3 className="font-bold text-sm text-slate-900 dark:text-white">
                      {p.title}
                    </h3>
                  </div>

                  <div className="flex items-center gap-1.5">
                    <select
                      value={p.status}
                      onChange={(e) =>
                        void updateMut.mutateAsync({
                          planId: p.id,
                          payload: {
                            status: e.target.value as LessonPlanStatus,
                          },
                        })
                      }
                      className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-2 py-1 text-[11px] font-semibold"
                    >
                      {PLAN_STATUSES.map((st) => (
                        <option key={st} value={st}>
                          {st.replace(/_/g, " ")}
                        </option>
                      ))}
                    </select>
                    {p.status === "DRAFT" && (
                      <button
                        type="button"
                        onClick={() => void deleteMut.mutateAsync(p.id)}
                        className="p-1 text-slate-400 hover:text-rose-500 cursor-pointer"
                        title="Delete Draft"
                      >
                        <Trash2 className="w-3.5 h-3.5" />
                      </button>
                    )}
                  </div>
                </div>

                <div className="flex flex-wrap items-center gap-3 text-xs text-slate-500">
                  {p.scheduledDate && (
                    <span className="inline-flex items-center gap-1">
                      <Calendar className="w-3.5 h-3.5" />
                      {new Date(p.scheduledDate).toLocaleDateString("en-IN", {
                        timeZone: "Asia/Kolkata",
                      })}
                    </span>
                  )}
                  <span className="inline-flex items-center gap-1">
                    <Clock className="w-3.5 h-3.5" /> {p.durationMinutes} min
                  </span>
                </div>

                {p.objectives && (
                  <div className="text-xs text-slate-600 dark:text-slate-300">
                    <span className="font-semibold text-slate-800 dark:text-slate-200">
                      Objectives:{" "}
                    </span>
                    {p.objectives}
                  </div>
                )}
                {p.materialsNotes && (
                  <div className="text-xs text-slate-600 dark:text-slate-300 flex items-start gap-1">
                    <BookOpen className="w-3.5 h-3.5 shrink-0 mt-0.5 text-cyan-500" />
                    <span>{p.materialsNotes}</span>
                  </div>
                )}
                {p.homeworkNotes && (
                  <div className="text-xs text-slate-500">
                    Homework: {p.homeworkNotes}
                  </div>
                )}
              </div>
            ))}
          </div>
        )}

        {/* Create Modal */}
        {showCreate && (
          <div className="fixed inset-0 z-50 bg-black/60 flex items-center justify-center p-4">
            <form
              onSubmit={handleCreate}
              className="w-full max-w-lg rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 p-5 space-y-3"
            >
              <div className="flex items-center justify-between">
                <h3 className="font-bold text-sm">Create Lesson Plan</h3>
                <button
                  type="button"
                  onClick={() => setShowCreate(false)}
                  className="cursor-pointer text-slate-500"
                >
                  <X className="w-4 h-4" />
                </button>
              </div>

              <div className="grid grid-cols-2 gap-2">
                <select
                  required
                  value={courseId}
                  onChange={(e) => {
                    setCourseId(e.target.value);
                    setSubjectId("");
                    setChapterId("");
                  }}
                  className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-xs"
                >
                  <option value="">Select Course...</option>
                  {courses.map((c) => (
                    <option key={c.id} value={c.id}>
                      {c.code} — {c.title}
                    </option>
                  ))}
                </select>
                <select
                  value={subjectId}
                  onChange={(e) => {
                    setSubjectId(e.target.value);
                    setChapterId("");
                  }}
                  className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-xs"
                >
                  <option value="">Subject (Optional)</option>
                  {subjects.map((s) => (
                    <option key={s.id} value={s.id}>
                      {s.name}
                    </option>
                  ))}
                </select>
                <select
                  value={chapterId}
                  onChange={(e) => setChapterId(e.target.value)}
                  disabled={!subjectId}
                  className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-xs"
                >
                  <option value="">Chapter (Optional)</option>
                  {chapters.map((ch) => (
                    <option key={ch.id} value={ch.id}>
                      {ch.title}
                    </option>
                  ))}
                </select>
                <select
                  value={status}
                  onChange={(e) =>
                    setStatus(e.target.value as LessonPlanStatus)
                  }
                  className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-xs"
                >
                  {PLAN_STATUSES.map((st) => (
                    <option key={st} value={st}>
                      {st.replace(/_/g, " ")}
                    </option>
                  ))}
                </select>
              </div>

              <input
                required
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                placeholder="Lesson Plan Title"
                className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
              />

              <div className="grid grid-cols-2 gap-2">
                <input
                  type="date"
                  value={scheduledDate}
                  onChange={(e) => setScheduledDate(e.target.value)}
                  className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-xs"
                />
                <input
                  type="number"
                  min={15}
                  max={360}
                  value={durationMinutes}
                  onChange={(e) => setDurationMinutes(Number(e.target.value))}
                  placeholder="Duration (min)"
                  className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-xs"
                />
              </div>

              <textarea
                rows={2}
                value={objectives}
                onChange={(e) => setObjectives(e.target.value)}
                placeholder="Learning objectives..."
                className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-xs"
              />
              <textarea
                rows={2}
                value={materialsNotes}
                onChange={(e) => setMaterialsNotes(e.target.value)}
                placeholder="Teaching materials & references..."
                className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-xs"
              />
              <input
                value={homeworkNotes}
                onChange={(e) => setHomeworkNotes(e.target.value)}
                placeholder="Homework / Assignment follow-up (Optional)"
                className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-xs"
              />

              <div className="flex justify-end gap-2">
                <button
                  type="button"
                  onClick={() => setShowCreate(false)}
                  className="px-3.5 py-2 rounded-lg border border-slate-300 dark:border-slate-700 text-xs font-semibold cursor-pointer"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={createMut.isPending}
                  className="px-4 py-2 rounded-lg bg-cyan-600 text-white text-xs font-semibold cursor-pointer"
                >
                  Create Plan
                </button>
              </div>
            </form>
          </div>
        )}
      </div>
    </RolePanelShell>
  );
}
