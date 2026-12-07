"use client";

import React, { useState } from "react";
import Link from "next/link";
import { RolePanelShell } from "@/features/dashboards/components/RolePanelShell";
import { useCoursesListQuery } from "@/features/courses/hooks/courses.hook";
import { useStudentPerformanceQuery } from "../hooks/academic-suite.hook";
import {
  Award,
  BookOpen,
  CalendarCheck,
  CheckCircle2,
  Clock,
  FileCheck,
  AlertTriangle,
  TrendingUp,
} from "lucide-react";

export function StudentPerformanceView() {
  const [courseId, setCourseId] = useState<string>("");
  const [from, setFrom] = useState<string>("");
  const [to, setTo] = useState<string>("");

  const { data: coursesData } = useCoursesListQuery();
  const courses = Array.isArray(coursesData)
    ? coursesData
    : (coursesData?.items ?? []);
  const { data, isLoading, error } = useStudentPerformanceQuery({
    courseId: courseId || undefined,
    from: from || undefined,
    to: to || undefined,
  });

  const kpis = data?.kpis;

  return (
    <RolePanelShell
      role="STUDENT"
      activeKey="performance"
      title="My Performance Analysis"
    >
      <div className="space-y-6">
        {/* Filter Bar */}
        <div className="flex flex-wrap items-end gap-3 rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4">
          <div className="min-w-[200px] flex-1">
            <label className="block text-xs font-semibold text-slate-600 dark:text-slate-400 mb-1">
              Course
            </label>
            <select
              value={courseId}
              onChange={(e) => setCourseId(e.target.value)}
              className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
            >
              <option value="">All Enrolled Courses</option>
              {courses.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.code} — {c.title}
                </option>
              ))}
            </select>
          </div>
          <div>
            <label className="block text-xs font-semibold text-slate-600 dark:text-slate-400 mb-1">
              From
            </label>
            <input
              type="date"
              value={from}
              onChange={(e) => setFrom(e.target.value)}
              className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
            />
          </div>
          <div>
            <label className="block text-xs font-semibold text-slate-600 dark:text-slate-400 mb-1">
              To
            </label>
            <input
              type="date"
              value={to}
              onChange={(e) => setTo(e.target.value)}
              className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
            />
          </div>
          {(courseId || from || to) && (
            <button
              type="button"
              onClick={() => {
                setCourseId("");
                setFrom("");
                setTo("");
              }}
              className="px-3 py-2 rounded-lg border border-slate-300 dark:border-slate-700 text-xs font-semibold cursor-pointer"
            >
              Reset
            </button>
          )}
        </div>

        {isLoading ? (
          <div className="py-12 text-center text-sm text-slate-500">
            Loading performance metrics...
          </div>
        ) : error || !data || !kpis ? (
          <div className="rounded-xl border border-rose-500/30 bg-rose-500/10 p-6 text-center text-sm text-rose-600 dark:text-rose-300">
            Unable to load performance analytics.
          </div>
        ) : (
          <>
            {/* 8 Overview KPIs */}
            <div className="grid grid-cols-2 md:grid-cols-4 gap-3">
              {[
                {
                  label: "Overall Score",
                  value: `${kpis.overallScorePercent}%`,
                  icon: Award,
                },
                {
                  label: "Attendance",
                  value: `${kpis.attendancePercent}%`,
                  icon: CalendarCheck,
                },
                {
                  label: "Exam Average",
                  value: `${kpis.examAveragePercent}%`,
                  icon: TrendingUp,
                },
                {
                  label: "Assignment Completion",
                  value: `${kpis.assignmentCompletionPercent}%`,
                  icon: FileCheck,
                },
                {
                  label: "Enrolled Courses",
                  value: kpis.coursesEnrolled,
                  icon: BookOpen,
                },
                {
                  label: "Avg Course Progress",
                  value: `${kpis.averageCourseProgressPercent}%`,
                  icon: CheckCircle2,
                },
                {
                  label: "Live Study Hours",
                  value: `${kpis.studyHoursLogged}h`,
                  icon: Clock,
                },
                {
                  label: "Pending Assignments",
                  value: kpis.pendingAssignmentsCount,
                  icon: AlertTriangle,
                },
              ].map((card) => (
                <div
                  key={card.label}
                  className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4"
                >
                  <div className="flex items-center justify-between text-xs text-slate-500 dark:text-slate-400">
                    <span>{card.label}</span>
                    <card.icon className="w-4 h-4 text-cyan-500" />
                  </div>
                  <div className="mt-1 text-2xl font-bold text-slate-900 dark:text-white">
                    {card.value}
                  </div>
                </div>
              ))}
            </div>

            {/* Course-Wise Performance */}
            <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-5 space-y-4">
              <h2 className="text-sm font-bold text-slate-900 dark:text-white">
                Course Performance Breakdown
              </h2>
              {data.courseBreakdown.length === 0 ? (
                <p className="text-xs text-slate-500">
                  No active course enrollments found.
                </p>
              ) : (
                <div className="overflow-x-auto">
                  <table className="w-full text-xs text-left">
                    <thead className="border-b border-slate-200 dark:border-slate-800 text-slate-500">
                      <tr>
                        <th className="py-2">Course</th>
                        <th className="py-2">Progress</th>
                        <th className="py-2">Attendance</th>
                        <th className="py-2">Assignments</th>
                        <th className="py-2">Exam Avg</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-slate-200 dark:divide-slate-800">
                      {data.courseBreakdown.map((c) => (
                        <tr key={c.courseId}>
                          <td className="py-2.5 font-semibold text-slate-900 dark:text-white">
                            {c.courseCode} — {c.courseTitle}
                          </td>
                          <td className="py-2.5 w-36">
                            <div className="flex items-center gap-2">
                              <div className="flex-1 h-2 rounded-full bg-slate-200 dark:bg-slate-800 overflow-hidden">
                                <div
                                  className="h-full bg-cyan-500 rounded-full"
                                  style={{
                                    width: `${Math.min(100, c.progressPercent)}%`,
                                  }}
                                />
                              </div>
                              <span>{c.progressPercent}%</span>
                            </div>
                          </td>
                          <td className="py-2.5">{c.attendancePercent}%</td>
                          <td className="py-2.5">
                            {c.submittedAssignments}/{c.totalAssignments}
                            {c.assignmentScorePercent !== null
                              ? ` (${c.assignmentScorePercent}%)`
                              : ""}
                          </td>
                          <td className="py-2.5">
                            {c.examScorePercent !== null
                              ? `${c.examScorePercent}%`
                              : "—"}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </div>

            {/* Exam Trend + Attendance Trend */}
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
              <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-5 space-y-3">
                <h2 className="text-sm font-bold text-slate-900 dark:text-white">
                  Exam Score History
                </h2>
                {data.examTrend.length === 0 ? (
                  <p className="text-xs text-slate-500">
                    No completed exams yet.
                  </p>
                ) : (
                  <div className="space-y-2.5">
                    {data.examTrend.map((ex) => (
                      <div key={ex.attemptId} className="space-y-1">
                        <div className="flex items-center justify-between text-xs">
                          <span className="font-medium text-slate-900 dark:text-white">
                            {ex.examTitle} ({ex.courseCode})
                          </span>
                          <span
                            className={`font-bold ${
                              ex.passed
                                ? "text-emerald-600 dark:text-emerald-400"
                                : "text-rose-500"
                            }`}
                          >
                            {ex.score}/{ex.totalMarks} ({ex.percentage}%)
                          </span>
                        </div>
                        <div className="h-2 rounded-full bg-slate-200 dark:bg-slate-800 overflow-hidden">
                          <div
                            className={`h-full rounded-full ${
                              ex.passed ? "bg-emerald-500" : "bg-rose-500"
                            }`}
                            style={{
                              width: `${Math.min(100, ex.percentage)}%`,
                            }}
                          />
                        </div>
                      </div>
                    ))}
                  </div>
                )}
              </div>

              <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-5 space-y-3">
                <h2 className="text-sm font-bold text-slate-900 dark:text-white">
                  Attendance Breakdown ({data.attendanceSummary.totalSessions}{" "}
                  Sessions)
                </h2>
                <div className="grid grid-cols-4 gap-2 text-center text-xs">
                  <div className="rounded-lg bg-emerald-500/10 p-2">
                    <div className="font-bold text-emerald-600 dark:text-emerald-400">
                      {data.attendanceSummary.present}
                    </div>
                    <div className="text-slate-500">Present</div>
                  </div>
                  <div className="rounded-lg bg-amber-500/10 p-2">
                    <div className="font-bold text-amber-600 dark:text-amber-400">
                      {data.attendanceSummary.late}
                    </div>
                    <div className="text-slate-500">Late</div>
                  </div>
                  <div className="rounded-lg bg-rose-500/10 p-2">
                    <div className="font-bold text-rose-600 dark:text-rose-400">
                      {data.attendanceSummary.absent}
                    </div>
                    <div className="text-slate-500">Absent</div>
                  </div>
                  <div className="rounded-lg bg-slate-500/10 p-2">
                    <div className="font-bold text-slate-600 dark:text-slate-300">
                      {data.attendanceSummary.excused}
                    </div>
                    <div className="text-slate-500">Excused</div>
                  </div>
                </div>
                {data.attendanceSummary.monthlyTrend.length > 0 && (
                  <div className="space-y-2 pt-2">
                    {data.attendanceSummary.monthlyTrend.map((m) => (
                      <div
                        key={m.month}
                        className="flex items-center gap-2 text-xs"
                      >
                        <span className="w-16 font-mono text-slate-500">
                          {m.month}
                        </span>
                        <div className="flex-1 h-2 rounded-full bg-slate-200 dark:bg-slate-800 overflow-hidden">
                          <div
                            className="h-full bg-cyan-500 rounded-full"
                            style={{ width: `${Math.min(100, m.percentage)}%` }}
                          />
                        </div>
                        <span className="w-16 text-right font-semibold">
                          {m.present}/{m.total} ({m.percentage}%)
                        </span>
                      </div>
                    ))}
                  </div>
                )}
              </div>
            </div>

            {/* Weak Areas / Actionable Focus */}
            {data.weakAreas.length > 0 && (
              <div className="rounded-xl border border-amber-500/30 bg-amber-500/5 p-5 space-y-3">
                <div className="flex items-center justify-between">
                  <h2 className="text-sm font-bold text-amber-700 dark:text-amber-300">
                    Focus Areas
                  </h2>
                  <Link
                    href="/student/ai-doubts"
                    className="text-xs font-semibold text-cyan-600 dark:text-cyan-400 underline"
                  >
                    Practice with AI Doubt Solver
                  </Link>
                </div>
                <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
                  {data.weakAreas.map((w, idx) => (
                    <div
                      key={`${w.label}-${idx}`}
                      className="rounded-lg border border-amber-500/20 bg-white dark:bg-slate-900 p-3 text-xs space-y-1"
                    >
                      <div className="flex items-center justify-between font-semibold text-slate-900 dark:text-white">
                        <span>{w.label}</span>
                        <span className="text-amber-600 dark:text-amber-400">
                          {w.metricValue}% (Target {w.threshold}%)
                        </span>
                      </div>
                      <p className="text-slate-600 dark:text-slate-400">
                        {w.recommendation}
                      </p>
                    </div>
                  ))}
                </div>
              </div>
            )}
          </>
        )}
      </div>
    </RolePanelShell>
  );
}
