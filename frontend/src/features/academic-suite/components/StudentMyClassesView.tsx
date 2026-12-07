"use client";

import React, { useMemo, useState } from "react";
import Link from "next/link";
import { RolePanelShell } from "@/features/dashboards/components/RolePanelShell";
import {
  useCoursesListQuery,
  useEnrollmentsListQuery,
} from "@/features/courses/hooks/courses.hook";
import {
  useLiveClassesQuery,
  useRecordingsQuery,
} from "@/features/live-learning/hooks/live-learning.hook";
import {
  useAnnouncementsQuery,
  useDoubtsQuery,
  useMaterialsLibraryQuery,
} from "../hooks/academic-suite.hook";
import {
  BookOpen,
  Video,
  Film,
  FileText,
  HelpCircle,
  Megaphone,
  ArrowRight,
  Calendar,
} from "lucide-react";

type CourseHubTab =
  | "overview"
  | "live"
  | "recordings"
  | "materials"
  | "doubts"
  | "announcements";

export function StudentMyClassesView() {
  const { data: enrollments = [], isLoading } = useEnrollmentsListQuery();
  const { data: coursesData } = useCoursesListQuery();
  const courses = Array.isArray(coursesData)
    ? coursesData
    : (coursesData?.items ?? []);
  const [selectedCourseId, setSelectedCourseId] = useState<string>("");
  const [activeTab, setActiveTab] = useState<CourseHubTab>("overview");

  const activeEnrollments = useMemo(
    () =>
      enrollments.filter(
        (e) => e.status === "ACTIVE" || e.status === "COMPLETED",
      ),
    [enrollments],
  );

  const selectedCourse = useMemo(() => {
    const id =
      selectedCourseId ||
      activeEnrollments[0]?.courseId ||
      courses[0]?.id ||
      "";
    return courses.find((c) => c.id === id) || null;
  }, [selectedCourseId, activeEnrollments, courses]);

  const cid = selectedCourse?.id || "";
  const { data: liveClasses = [] } = useLiveClassesQuery(
    cid ? { courseId: cid } : undefined,
  );
  const { data: recordings = [] } = useRecordingsQuery(
    cid ? { courseId: cid } : undefined,
  );
  const { data: materials = [] } = useMaterialsLibraryQuery(
    cid ? { courseId: cid } : undefined,
  );
  const { data: doubts = [] } = useDoubtsQuery(
    cid ? { courseId: cid } : undefined,
  );
  const { data: announcements = [] } = useAnnouncementsQuery(
    cid ? { courseId: cid } : undefined,
  );

  return (
    <RolePanelShell role="STUDENT" activeKey="my-classes" title="My Classes">
      <div className="space-y-5">
        {isLoading ? (
          <div className="py-10 text-center text-sm text-slate-500">
            Loading your classes...
          </div>
        ) : activeEnrollments.length === 0 ? (
          <div className="rounded-xl border border-dashed border-slate-300 dark:border-slate-800 p-10 text-center space-y-3">
            <p className="text-sm text-slate-500">
              No active class enrollments yet.
            </p>
            <Link
              href="/student/courses"
              className="inline-flex items-center gap-1.5 px-4 py-2 rounded-lg bg-cyan-600 text-white text-xs font-semibold"
            >
              Browse Courses <ArrowRight className="w-3.5 h-3.5" />
            </Link>
          </div>
        ) : (
          <>
            {/* Enrolled Course Selector Cards */}
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-3">
              {activeEnrollments.map((enr) => {
                const isSelected = enr.courseId === cid;
                return (
                  <button
                    key={enr.id}
                    type="button"
                    onClick={() => setSelectedCourseId(enr.courseId)}
                    className={`text-left rounded-xl border p-4 transition cursor-pointer ${
                      isSelected
                        ? "border-cyan-500 bg-cyan-500/10"
                        : "border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 hover:border-cyan-500/50"
                    }`}
                  >
                    <div className="flex items-center justify-between text-xs">
                      <span className="font-mono text-cyan-600 dark:text-cyan-400">
                        {enr.courseCode}
                      </span>
                      <span className="font-semibold text-slate-600 dark:text-slate-300">
                        {Math.round(Number(enr.progressPercent || 0))}%
                      </span>
                    </div>
                    <div className="mt-1 font-bold text-sm text-slate-900 dark:text-white">
                      {enr.courseTitle}
                    </div>
                    <div className="mt-2 h-1.5 rounded-full bg-slate-200 dark:bg-slate-800 overflow-hidden">
                      <div
                        className="h-full bg-cyan-500 rounded-full"
                        style={{
                          width: `${Math.min(100, Number(enr.progressPercent || 0))}%`,
                        }}
                      />
                    </div>
                  </button>
                );
              })}
            </div>

            {/* Course Workspace Hub */}
            {selectedCourse && (
              <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-5 space-y-4">
                <div className="flex flex-wrap items-center justify-between gap-2 border-b border-slate-200 dark:border-slate-800 pb-3">
                  <div>
                    <span className="text-xs font-mono text-cyan-600 dark:text-cyan-400">
                      {selectedCourse.code}
                    </span>
                    <h2 className="text-lg font-bold text-slate-900 dark:text-white">
                      {selectedCourse.title}
                    </h2>
                  </div>
                  <div className="flex flex-wrap gap-2 text-xs">
                    <Link
                      href="/student/assignments"
                      className="px-3 py-1.5 rounded-lg border border-slate-300 dark:border-slate-700 font-semibold"
                    >
                      Assignments
                    </Link>
                    <Link
                      href="/student/examinations"
                      className="px-3 py-1.5 rounded-lg border border-slate-300 dark:border-slate-700 font-semibold"
                    >
                      Exams
                    </Link>
                    <Link
                      href="/student/attendance"
                      className="px-3 py-1.5 rounded-lg border border-slate-300 dark:border-slate-700 font-semibold"
                    >
                      Attendance
                    </Link>
                  </div>
                </div>

                {/* Hub Tabs */}
                <div className="flex flex-wrap gap-1.5">
                  {(
                    [
                      { id: "overview", label: "Overview", icon: BookOpen },
                      {
                        id: "live",
                        label: `Live Classes (${liveClasses.length})`,
                        icon: Video,
                      },
                      {
                        id: "recordings",
                        label: `Recordings (${recordings.length})`,
                        icon: Film,
                      },
                      {
                        id: "materials",
                        label: `PDFs (${materials.length})`,
                        icon: FileText,
                      },
                      {
                        id: "doubts",
                        label: `Doubts (${doubts.length})`,
                        icon: HelpCircle,
                      },
                      {
                        id: "announcements",
                        label: `Announcements (${announcements.length})`,
                        icon: Megaphone,
                      },
                    ] as const
                  ).map((tab) => (
                    <button
                      key={tab.id}
                      type="button"
                      onClick={() => setActiveTab(tab.id)}
                      className={`px-3 py-1.5 rounded-lg text-xs font-semibold inline-flex items-center gap-1.5 cursor-pointer ${
                        activeTab === tab.id
                          ? "bg-cyan-600 text-white"
                          : "bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300"
                      }`}
                    >
                      <tab.icon className="w-3.5 h-3.5" /> {tab.label}
                    </button>
                  ))}
                </div>

                {/* Tab Content */}
                {activeTab === "overview" && (
                  <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 text-xs">
                    <div className="rounded-lg bg-slate-50 dark:bg-slate-950 p-3">
                      <div className="text-slate-500">Live Sessions</div>
                      <div className="text-xl font-bold mt-1">
                        {liveClasses.length}
                      </div>
                    </div>
                    <div className="rounded-lg bg-slate-50 dark:bg-slate-950 p-3">
                      <div className="text-slate-500">Recordings</div>
                      <div className="text-xl font-bold mt-1">
                        {recordings.length}
                      </div>
                    </div>
                    <div className="rounded-lg bg-slate-50 dark:bg-slate-950 p-3">
                      <div className="text-slate-500">Study PDFs</div>
                      <div className="text-xl font-bold mt-1">
                        {materials.length}
                      </div>
                    </div>
                    <div className="rounded-lg bg-slate-50 dark:bg-slate-950 p-3">
                      <div className="text-slate-500">My Doubts</div>
                      <div className="text-xl font-bold mt-1">
                        {doubts.length}
                      </div>
                    </div>
                  </div>
                )}

                {activeTab === "live" && (
                  <div className="space-y-2">
                    {liveClasses.length === 0 ? (
                      <p className="text-xs text-slate-500">
                        No live classes scheduled for this course.
                      </p>
                    ) : (
                      liveClasses.map((lc) => (
                        <div
                          key={lc.id}
                          className="rounded-lg border border-slate-200 dark:border-slate-800 p-3 flex items-center justify-between text-xs"
                        >
                          <div>
                            <div className="font-semibold text-slate-900 dark:text-white">
                              {lc.title}
                            </div>
                            <div className="text-slate-500 flex items-center gap-1 mt-0.5">
                              <Calendar className="w-3 h-3" />
                              {new Date(lc.scheduledStartAt).toLocaleString(
                                "en-IN",
                                {
                                  timeZone: "Asia/Kolkata",
                                },
                              )}
                            </div>
                          </div>
                          <Link
                            href="/student/live-classes"
                            className="px-3 py-1.5 rounded-lg bg-cyan-600 text-white font-semibold"
                          >
                            Open
                          </Link>
                        </div>
                      ))
                    )}
                  </div>
                )}

                {activeTab === "recordings" && (
                  <div className="space-y-2">
                    {recordings.length === 0 ? (
                      <p className="text-xs text-slate-500">
                        No recordings available yet.
                      </p>
                    ) : (
                      recordings.map((r) => (
                        <div
                          key={r.id}
                          className="rounded-lg border border-slate-200 dark:border-slate-800 p-3 flex items-center justify-between text-xs"
                        >
                          <span className="font-semibold">{r.title}</span>
                          <Link
                            href="/student/recorded-classes"
                            className="text-cyan-600 dark:text-cyan-400 font-semibold"
                          >
                            Watch
                          </Link>
                        </div>
                      ))
                    )}
                  </div>
                )}

                {activeTab === "materials" && (
                  <div className="space-y-2">
                    {materials.length === 0 ? (
                      <p className="text-xs text-slate-500">
                        No PDF materials uploaded yet.
                      </p>
                    ) : (
                      materials.map((m) => (
                        <div
                          key={m.id}
                          className="rounded-lg border border-slate-200 dark:border-slate-800 p-3 flex items-center justify-between text-xs"
                        >
                          <div>
                            <div className="font-semibold">{m.title}</div>
                            <div className="text-slate-500">
                              {m.category.replace(/_/g, " ")}
                            </div>
                          </div>
                          <Link
                            href="/student/pdf-downloads"
                            className="text-cyan-600 dark:text-cyan-400 font-semibold"
                          >
                            Open Library
                          </Link>
                        </div>
                      ))
                    )}
                  </div>
                )}

                {activeTab === "doubts" && (
                  <div className="space-y-2">
                    <div className="flex justify-end">
                      <Link
                        href="/student/doubts"
                        className="px-3 py-1.5 rounded-lg bg-cyan-600 text-white text-xs font-semibold"
                      >
                        Ask a Doubt
                      </Link>
                    </div>
                    {doubts.length === 0 ? (
                      <p className="text-xs text-slate-500">
                        No doubts raised for this course.
                      </p>
                    ) : (
                      doubts.map((d) => (
                        <div
                          key={d.id}
                          className="rounded-lg border border-slate-200 dark:border-slate-800 p-3 flex items-center justify-between text-xs"
                        >
                          <span className="font-semibold">{d.title}</span>
                          <span className="px-2 py-0.5 rounded bg-slate-100 dark:bg-slate-800">
                            {d.status}
                          </span>
                        </div>
                      ))
                    )}
                  </div>
                )}

                {activeTab === "announcements" && (
                  <div className="space-y-2">
                    {announcements.length === 0 ? (
                      <p className="text-xs text-slate-500">
                        No announcements for this course.
                      </p>
                    ) : (
                      announcements.map((a) => (
                        <div
                          key={a.id}
                          className="rounded-lg border border-slate-200 dark:border-slate-800 p-3 space-y-1 text-xs"
                        >
                          <div className="font-semibold text-slate-900 dark:text-white">
                            {a.title}
                          </div>
                          <p className="text-slate-600 dark:text-slate-400">
                            {a.body}
                          </p>
                        </div>
                      ))
                    )}
                  </div>
                )}
              </div>
            )}
          </>
        )}
      </div>
    </RolePanelShell>
  );
}
