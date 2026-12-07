"use client";

import React, { useState } from "react";
import { RolePanelShell } from "@/features/dashboards/components/RolePanelShell";
import { useCoursesListQuery } from "@/features/courses/hooks/courses.hook";
import {
  useChaptersQuery,
  useCreateChapterMutation,
  useCreateSubjectMutation,
  useCreateTopicMutation,
  useDeleteSubjectMutation,
  useSubjectsQuery,
  useTopicsQuery,
} from "../hooks/academic-suite.hook";
import { Layers, Plus, Shield, Trash2 } from "lucide-react";

export function MasterDataManagementView({
  role = "TEACHER",
}: {
  role?: "TEACHER" | "ADMIN";
}) {
  const [selectedSubjectId, setSelectedSubjectId] = useState("");
  const [selectedChapterId, setSelectedChapterId] = useState("");

  const [courseId, setCourseId] = useState("");
  const [subName, setSubName] = useState("");
  const [subCode, setSubCode] = useState("");
  const [chapterTitle, setChapterTitle] = useState("");
  const [topicTitle, setTopicTitle] = useState("");

  const { data: coursesData } = useCoursesListQuery();
  const courses = Array.isArray(coursesData)
    ? coursesData
    : (coursesData?.items ?? []);
  const { data: subjects = [] } = useSubjectsQuery();
  const { data: chapters = [] } = useChaptersQuery(selectedSubjectId);
  const { data: topics = [] } = useTopicsQuery(selectedChapterId);

  const createSubMut = useCreateSubjectMutation();
  const deleteSubMut = useDeleteSubjectMutation();
  const createChapMut = useCreateChapterMutation();
  const createTopicMut = useCreateTopicMutation();

  const handleAddSubject = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!subName.trim() || !subCode.trim()) return;
    const created = await createSubMut.mutateAsync({
      courseId: courseId || null,
      name: subName.trim(),
      code: subCode.trim().toUpperCase(),
    });
    setSubName("");
    setSubCode("");
    setSelectedSubjectId(created.id);
  };

  const handleAddChapter = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedSubjectId || !chapterTitle.trim()) return;
    const created = await createChapMut.mutateAsync({
      subjectId: selectedSubjectId,
      title: chapterTitle.trim(),
      orderIndex: chapters.length + 1,
    });
    setChapterTitle("");
    setSelectedChapterId(created.id);
  };

  const handleAddTopic = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedChapterId || !topicTitle.trim()) return;
    await createTopicMut.mutateAsync({
      chapterId: selectedChapterId,
      title: topicTitle.trim(),
      orderIndex: topics.length + 1,
    });
    setTopicTitle("");
  };

  return (
    <RolePanelShell
      role={role}
      activeKey="master-data"
      title="Academic Master Data"
    >
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-4">
        {/* Column 1: Subjects */}
        <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4 space-y-3">
          <div className="flex items-center justify-between">
            <h2 className="font-bold text-sm flex items-center gap-1.5">
              <Layers className="w-4 h-4 text-cyan-500" /> Subjects (
              {subjects.length})
            </h2>
          </div>
          <form onSubmit={handleAddSubject} className="space-y-2">
            <select
              value={courseId}
              onChange={(e) => setCourseId(e.target.value)}
              className="w-full rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-2.5 py-1.5 text-xs"
            >
              <option value="">Link Course (Optional)</option>
              {courses.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.code} — {c.title}
                </option>
              ))}
            </select>
            <div className="flex gap-2">
              <input
                required
                value={subCode}
                onChange={(e) => setSubCode(e.target.value)}
                placeholder="Code"
                className="w-24 rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-2.5 py-1.5 text-xs"
              />
              <input
                required
                value={subName}
                onChange={(e) => setSubName(e.target.value)}
                placeholder="Subject Name"
                className="flex-1 rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-2.5 py-1.5 text-xs"
              />
              <button
                type="submit"
                disabled={createSubMut.isPending}
                className="px-2.5 py-1.5 rounded-lg bg-cyan-600 text-white text-xs font-semibold cursor-pointer"
              >
                <Plus className="w-3.5 h-3.5" />
              </button>
            </div>
          </form>

          <div className="space-y-1.5 max-h-[420px] overflow-y-auto">
            {subjects.map((s) => (
              <div
                key={s.id}
                onClick={() => {
                  setSelectedSubjectId(s.id);
                  setSelectedChapterId("");
                }}
                className={`rounded-lg border p-2.5 text-xs cursor-pointer flex items-center justify-between gap-2 ${
                  selectedSubjectId === s.id
                    ? "border-cyan-500 bg-cyan-500/10"
                    : "border-slate-200 dark:border-slate-800 hover:bg-slate-50 dark:hover:bg-slate-800/60"
                }`}
              >
                <div>
                  <div className="font-semibold text-slate-900 dark:text-white">
                    {s.code} · {s.name}
                  </div>
                  <div className="flex items-center gap-1 text-[10px] text-slate-500 mt-0.5">
                    <Shield className="w-3 h-3" /> {s.scope}
                  </div>
                </div>
                {(role === "ADMIN" || s.scope === "TEACHER") && (
                  <button
                    type="button"
                    onClick={(e) => {
                      e.stopPropagation();
                      void deleteSubMut.mutateAsync(s.id);
                    }}
                    className="p-1 text-slate-400 hover:text-rose-500 cursor-pointer"
                  >
                    <Trash2 className="w-3.5 h-3.5" />
                  </button>
                )}
              </div>
            ))}
          </div>
        </div>

        {/* Column 2: Chapters */}
        <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4 space-y-3">
          <h2 className="font-bold text-sm">Chapters ({chapters.length})</h2>
          {!selectedSubjectId ? (
            <p className="text-xs text-slate-500">
              Select a subject to manage chapters.
            </p>
          ) : (
            <>
              <form onSubmit={handleAddChapter} className="flex gap-2">
                <input
                  required
                  value={chapterTitle}
                  onChange={(e) => setChapterTitle(e.target.value)}
                  placeholder="Chapter title..."
                  className="flex-1 rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-2.5 py-1.5 text-xs"
                />
                <button
                  type="submit"
                  disabled={createChapMut.isPending}
                  className="px-2.5 py-1.5 rounded-lg bg-cyan-600 text-white text-xs font-semibold cursor-pointer"
                >
                  <Plus className="w-3.5 h-3.5" />
                </button>
              </form>
              <div className="space-y-1.5 max-h-[420px] overflow-y-auto">
                {chapters.map((ch) => (
                  <button
                    key={ch.id}
                    type="button"
                    onClick={() => setSelectedChapterId(ch.id)}
                    className={`w-full text-left rounded-lg border p-2.5 text-xs cursor-pointer ${
                      selectedChapterId === ch.id
                        ? "border-cyan-500 bg-cyan-500/10"
                        : "border-slate-200 dark:border-slate-800 hover:bg-slate-50 dark:hover:bg-slate-800/60"
                    }`}
                  >
                    <div className="font-semibold text-slate-900 dark:text-white">
                      {ch.orderIndex}. {ch.title}
                    </div>
                    <div className="text-[10px] text-slate-500">{ch.scope}</div>
                  </button>
                ))}
              </div>
            </>
          )}
        </div>

        {/* Column 3: Topics */}
        <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4 space-y-3">
          <h2 className="font-bold text-sm">Topics ({topics.length})</h2>
          {!selectedChapterId ? (
            <p className="text-xs text-slate-500">
              Select a chapter to manage topics.
            </p>
          ) : (
            <>
              <form onSubmit={handleAddTopic} className="flex gap-2">
                <input
                  required
                  value={topicTitle}
                  onChange={(e) => setTopicTitle(e.target.value)}
                  placeholder="Topic title..."
                  className="flex-1 rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-2.5 py-1.5 text-xs"
                />
                <button
                  type="submit"
                  disabled={createTopicMut.isPending}
                  className="px-2.5 py-1.5 rounded-lg bg-cyan-600 text-white text-xs font-semibold cursor-pointer"
                >
                  <Plus className="w-3.5 h-3.5" />
                </button>
              </form>
              <div className="space-y-1.5 max-h-[420px] overflow-y-auto">
                {topics.map((t) => (
                  <div
                    key={t.id}
                    className="rounded-lg border border-slate-200 dark:border-slate-800 p-2.5 text-xs"
                  >
                    <div className="font-semibold text-slate-900 dark:text-white">
                      {t.orderIndex}. {t.title}
                    </div>
                    <div className="text-[10px] text-slate-500">{t.scope}</div>
                  </div>
                ))}
              </div>
            </>
          )}
        </div>
      </div>
    </RolePanelShell>
  );
}
