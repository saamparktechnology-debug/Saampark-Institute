"use client";

import React, { useState } from "react";
import { RolePanelShell } from "@/features/dashboards/components/RolePanelShell";
import { useCoursesListQuery } from "@/features/courses/hooks/courses.hook";
import {
  useMaterialsLibraryQuery,
  useSubjectsQuery,
} from "../hooks/academic-suite.hook";
import {
  AccessibleMaterialItem,
  MaterialCategoryType,
} from "../types/academic-suite.types";
import { Download, Eye, FileText, Search, X } from "lucide-react";

const CATEGORY_OPTIONS: Array<{
  value: MaterialCategoryType | "";
  label: string;
}> = [
  { value: "", label: "All Categories" },
  { value: "NOTES", label: "Lecture Notes" },
  { value: "SYLLABUS", label: "Syllabus" },
  { value: "WORKSHEET", label: "Worksheets" },
  { value: "ASSIGNMENT_SHEET", label: "Assignment Sheets" },
  { value: "QUESTION_PAPER", label: "Previous Question Papers" },
  { value: "SAMPLE_PAPER", label: "Sample Papers" },
  { value: "FORMULA_SHEET", label: "Formula Sheets" },
  { value: "REVISION_GUIDE", label: "Revision Guides" },
  { value: "SLIDES", label: "Presentation Slides" },
  { value: "REFERENCE_BOOK", label: "Reference Books" },
  { value: "OTHER", label: "Other Resources" },
];

function formatBytes(bytes: number) {
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(2)} MB`;
}

export function PdfDownloadLibraryView({
  pdfOnlyDefault = true,
  activeKey = "pdf-downloads",
  title = "PDF Downloads",
}: {
  pdfOnlyDefault?: boolean;
  activeKey?: string;
  title?: string;
}) {
  const [courseId, setCourseId] = useState("");
  const [subjectId, setSubjectId] = useState("");
  const [category, setCategory] = useState("");
  const [search, setSearch] = useState("");
  const [sort, setSort] = useState("newest");
  const [pdfOnly, setPdfOnly] = useState(pdfOnlyDefault);
  const [previewItem, setPreviewItem] = useState<AccessibleMaterialItem | null>(
    null,
  );

  const { data: coursesData } = useCoursesListQuery();
  const courses = Array.isArray(coursesData)
    ? coursesData
    : (coursesData?.items ?? []);
  const { data: subjects = [] } = useSubjectsQuery(
    courseId ? { courseId } : undefined,
  );
  const { data: items = [], isLoading } = useMaterialsLibraryQuery({
    courseId: courseId || undefined,
    subjectId: subjectId || undefined,
    category: category || undefined,
    search: search.trim() || undefined,
    sort,
    pdfOnly,
  });

  const apiBase =
    process.env.NEXT_PUBLIC_API_URL?.replace(/\/api\/v1\/?$/, "") || "";
  const resolveStreamUrl = (url: string) =>
    url.startsWith("http") ? url : `${apiBase}${url}`;

  return (
    <RolePanelShell role="STUDENT" activeKey={activeKey} title={title}>
      <div className="space-y-5">
        {/* Search & Filters */}
        <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4 grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-6 gap-3">
          <div className="lg:col-span-2 relative">
            <Search className="w-4 h-4 text-slate-400 absolute left-3 top-2.5" />
            <input
              type="text"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search title or filename..."
              className="w-full pl-9 pr-3 py-2 rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 text-sm"
            />
          </div>

          <select
            value={courseId}
            onChange={(e) => {
              setCourseId(e.target.value);
              setSubjectId("");
            }}
            className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
          >
            <option value="">All Courses</option>
            {courses.map((c) => (
              <option key={c.id} value={c.id}>
                {c.code} — {c.title}
              </option>
            ))}
          </select>

          <select
            value={subjectId}
            onChange={(e) => setSubjectId(e.target.value)}
            className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
          >
            <option value="">All Subjects</option>
            {subjects.map((s) => (
              <option key={s.id} value={s.id}>
                {s.name}
              </option>
            ))}
          </select>

          <select
            value={category}
            onChange={(e) => setCategory(e.target.value)}
            className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
          >
            {CATEGORY_OPTIONS.map((opt) => (
              <option key={opt.value} value={opt.value}>
                {opt.label}
              </option>
            ))}
          </select>

          <select
            value={sort}
            onChange={(e) => setSort(e.target.value)}
            className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm"
          >
            <option value="newest">Newest First</option>
            <option value="oldest">Oldest First</option>
            <option value="title_asc">Title A–Z</option>
            <option value="size_desc">Largest First</option>
          </select>
        </div>

        <div className="flex items-center justify-between text-xs text-slate-500">
          <span>{items.length} file(s) available</span>
          <label className="inline-flex items-center gap-2 cursor-pointer">
            <input
              type="checkbox"
              checked={pdfOnly}
              onChange={(e) => setPdfOnly(e.target.checked)}
            />
            PDF files only
          </label>
        </div>

        {/* File Cards */}
        {isLoading ? (
          <div className="py-10 text-center text-sm text-slate-500">
            Loading documents...
          </div>
        ) : items.length === 0 ? (
          <div className="rounded-xl border border-dashed border-slate-300 dark:border-slate-800 p-10 text-center text-sm text-slate-500">
            No matching study documents found.
          </div>
        ) : (
          <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
            {items.map((item) => (
              <div
                key={item.id}
                className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4 flex flex-col justify-between gap-3"
              >
                <div className="space-y-2">
                  <div className="flex items-start justify-between gap-2">
                    <span className="px-2 py-0.5 rounded bg-cyan-500/15 text-cyan-700 dark:text-cyan-300 text-[11px] font-semibold">
                      {item.category.replace(/_/g, " ")}
                    </span>
                    <span className="text-[11px] font-mono text-slate-500">
                      {formatBytes(item.sizeBytes)}
                    </span>
                  </div>
                  <div className="flex items-start gap-2">
                    <FileText className="w-4 h-4 text-rose-500 shrink-0 mt-0.5" />
                    <h3 className="font-semibold text-sm text-slate-900 dark:text-white leading-snug">
                      {item.title}
                    </h3>
                  </div>
                  <div className="text-xs text-slate-500 space-y-0.5">
                    <div>
                      {item.courseCode}{" "}
                      {item.subjectName ? `· ${item.subjectName}` : ""}
                    </div>
                    <div className="truncate font-mono text-[11px]">
                      {item.fileName}
                    </div>
                  </div>
                </div>

                <div className="flex items-center gap-2 pt-2 border-t border-slate-200 dark:border-slate-800">
                  {item.mimeType.includes("pdf") && (
                    <button
                      type="button"
                      onClick={() => setPreviewItem(item)}
                      className="flex-1 py-1.5 px-3 rounded-lg border border-slate-300 dark:border-slate-700 text-xs font-semibold inline-flex items-center justify-center gap-1.5 cursor-pointer hover:bg-slate-100 dark:hover:bg-slate-800"
                    >
                      <Eye className="w-3.5 h-3.5" /> Preview
                    </button>
                  )}
                  <a
                    href={resolveStreamUrl(item.signedDownloadUrl)}
                    download={item.fileName}
                    className="flex-1 py-1.5 px-3 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-xs font-semibold inline-flex items-center justify-center gap-1.5"
                  >
                    <Download className="w-3.5 h-3.5" /> Download
                  </a>
                </div>
              </div>
            ))}
          </div>
        )}

        {/* Inline PDF Preview Modal */}
        {previewItem && (
          <div className="fixed inset-0 z-50 bg-black/75 flex items-center justify-center p-4">
            <div className="w-full max-w-5xl h-[88vh] rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 flex flex-col overflow-hidden">
              <div className="flex items-center justify-between px-4 py-3 border-b border-slate-200 dark:border-slate-800">
                <div className="font-semibold text-sm text-slate-900 dark:text-white truncate">
                  {previewItem.title}
                </div>
                <div className="flex items-center gap-2">
                  <a
                    href={resolveStreamUrl(previewItem.signedDownloadUrl)}
                    download={previewItem.fileName}
                    className="px-3 py-1.5 rounded-lg bg-cyan-600 text-white text-xs font-semibold inline-flex items-center gap-1"
                  >
                    <Download className="w-3.5 h-3.5" /> Download
                  </a>
                  <button
                    type="button"
                    onClick={() => setPreviewItem(null)}
                    className="p-1.5 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-800 cursor-pointer"
                  >
                    <X className="w-4 h-4" />
                  </button>
                </div>
              </div>
              <iframe
                src={resolveStreamUrl(previewItem.previewUrl)}
                title={previewItem.title}
                className="flex-1 w-full border-0 bg-slate-950"
              />
            </div>
          </div>
        )}
      </div>
    </RolePanelShell>
  );
}
