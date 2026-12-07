"use client";

import React, { useRef, useState } from "react";
import { RolePanelShell } from "@/features/dashboards/components/RolePanelShell";
import { useCoursesListQuery } from "@/features/courses/hooks/courses.hook";
import {
  useAiConversationDetailQuery,
  useAiConversationsQuery,
  useAiTutorStatusQuery,
  useCreateAiConversationMutation,
  useDeleteAiConversationMutation,
  useRegenerateAiReplyMutation,
  useSendAiMessageMutation,
  useSubjectsQuery,
} from "../hooks/academic-suite.hook";
import {
  Sparkles,
  Send,
  Plus,
  Trash2,
  RefreshCw,
  Paperclip,
  X,
  MessageSquare,
} from "lucide-react";

export function AiDoubtSolverView() {
  const [selectedId, setSelectedId] = useState<string>("");
  const [courseId, setCourseId] = useState<string>("");
  const [subjectId, setSubjectId] = useState<string>("");
  const [question, setQuestion] = useState<string>("");
  const [attachment, setAttachment] = useState<{
    base64: string;
    mime: string;
    name: string;
  } | null>(null);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const fileInputRef = useRef<HTMLInputElement | null>(null);

  const { data: status } = useAiTutorStatusQuery();
  const { data: coursesData } = useCoursesListQuery();
  const courses = Array.isArray(coursesData)
    ? coursesData
    : (coursesData?.items ?? []);
  const { data: subjects = [] } = useSubjectsQuery(
    courseId ? { courseId } : undefined,
  );
  const { data: conversations = [], isLoading: loadingList } =
    useAiConversationsQuery();
  const { data: activeConv } = useAiConversationDetailQuery(selectedId);

  const createMutation = useCreateAiConversationMutation();
  const sendMutation = useSendAiMessageMutation();
  const regenerateMutation = useRegenerateAiReplyMutation();
  const deleteMutation = useDeleteAiConversationMutation();

  const handleFileSelect = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    if (file.size > 4 * 1024 * 1024) {
      setErrorMsg("Attachment must be under 4 MB.");
      return;
    }
    const reader = new FileReader();
    reader.onload = () => {
      const result = String(reader.result || "");
      const base64 = result.includes(",") ? result.split(",")[1] : result;
      setAttachment({
        base64,
        mime: file.type || "application/octet-stream",
        name: file.name,
      });
    };
    reader.readAsDataURL(file);
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const trimmed = question.trim();
    if (!trimmed) return;
    setErrorMsg(null);

    const formattedAttachment = attachment
      ? {
          fileName: attachment.name,
          mimeType: attachment.mime,
          base64Data: attachment.base64,
        }
      : null;

    try {
      let targetConversationId = selectedId;
      if (!targetConversationId) {
        const created = await createMutation.mutateAsync({
          courseId: courseId || null,
          subjectId: subjectId || null,
          title: trimmed.slice(0, 80),
        });
        targetConversationId = created.id;
        setSelectedId(created.id);
      }

      await sendMutation.mutateAsync({
        conversationId: targetConversationId,
        payload: {
          question: trimmed,
          attachment: formattedAttachment,
        },
      });

      setQuestion("");
      setAttachment(null);
      if (fileInputRef.current) fileInputRef.current.value = "";
    } catch (err: unknown) {
      const axiosMsg = (err as { response?: { data?: { message?: string } } })
        ?.response?.data?.message;
      setErrorMsg(
        axiosMsg ||
          (err instanceof Error ? err.message : "Unable to get AI response."),
      );
    }
  };

  const isBusy =
    createMutation.isPending ||
    sendMutation.isPending ||
    regenerateMutation.isPending;

  return (
    <RolePanelShell
      role="STUDENT"
      activeKey="ai-doubts"
      title="AI Doubt Solver"
    >
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-4 min-h-[620px]">
        {/* Left Sidebar: History */}
        <div className="lg:col-span-4 xl:col-span-3 rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-3 flex flex-col gap-3">
          <button
            type="button"
            onClick={() => {
              setSelectedId("");
              setErrorMsg(null);
            }}
            className="w-full py-2 px-3 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-xs font-bold inline-flex items-center justify-center gap-1.5 cursor-pointer"
          >
            <Plus className="w-4 h-4" /> New Doubt Chat
          </button>

          {status && (
            <div className="rounded-lg bg-slate-100 dark:bg-slate-800/80 px-3 py-2 text-[11px] flex items-center justify-between">
              <span className="font-semibold text-slate-700 dark:text-slate-300">
                {status.configured
                  ? `AI Online (${status.model})`
                  : "AI Key Not Configured"}
              </span>
              <span
                className={`w-2 h-2 rounded-full ${
                  status.configured ? "bg-emerald-500" : "bg-amber-500"
                }`}
              />
            </div>
          )}

          <div className="flex-1 overflow-y-auto space-y-1.5">
            {loadingList ? (
              <div className="text-xs text-slate-500 p-2">
                Loading history...
              </div>
            ) : conversations.length === 0 ? (
              <div className="text-xs text-slate-500 p-3 text-center">
                No saved doubt chats.
              </div>
            ) : (
              conversations.map((conv) => (
                <div
                  key={conv.id}
                  onClick={() => setSelectedId(conv.id)}
                  className={`group rounded-lg p-2.5 cursor-pointer flex items-start justify-between gap-2 text-xs ${
                    selectedId === conv.id
                      ? "bg-cyan-500/15 border border-cyan-500/40 text-slate-900 dark:text-white"
                      : "hover:bg-slate-100 dark:hover:bg-slate-800/70 text-slate-700 dark:text-slate-300"
                  }`}
                >
                  <div className="min-w-0 flex-1">
                    <div className="font-semibold truncate flex items-center gap-1.5">
                      <MessageSquare className="w-3.5 h-3.5 shrink-0 text-cyan-500" />
                      <span className="truncate">{conv.title}</span>
                    </div>
                    {conv.courseCode && (
                      <div className="text-[11px] text-slate-500 mt-0.5">
                        {conv.courseCode}
                      </div>
                    )}
                  </div>
                  <button
                    type="button"
                    onClick={async (e) => {
                      e.stopPropagation();
                      await deleteMutation.mutateAsync(conv.id);
                      if (selectedId === conv.id) setSelectedId("");
                    }}
                    className="opacity-0 group-hover:opacity-100 text-rose-500 hover:text-rose-400 p-1 cursor-pointer"
                    title="Delete chat"
                  >
                    <Trash2 className="w-3.5 h-3.5" />
                  </button>
                </div>
              ))
            )}
          </div>
        </div>

        {/* Right Main Chat Workspace */}
        <div className="lg:col-span-8 xl:col-span-9 rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 flex flex-col">
          {/* Context Header */}
          <div className="border-b border-slate-200 dark:border-slate-800 p-3 flex flex-wrap items-center justify-between gap-2">
            <div className="flex flex-wrap items-center gap-2">
              <Sparkles className="w-4 h-4 text-cyan-500" />
              <select
                value={courseId}
                onChange={(e) => {
                  setCourseId(e.target.value);
                  setSubjectId("");
                }}
                disabled={Boolean(selectedId)}
                className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-2.5 py-1.5 text-xs"
              >
                <option value="">Course Context (Optional)</option>
                {courses.map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.code} — {c.title}
                  </option>
                ))}
              </select>
              <select
                value={subjectId}
                onChange={(e) => setSubjectId(e.target.value)}
                disabled={Boolean(selectedId) || subjects.length === 0}
                className="rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-2.5 py-1.5 text-xs"
              >
                <option value="">Subject (Optional)</option>
                {subjects.map((s) => (
                  <option key={s.id} value={s.id}>
                    {s.name}
                  </option>
                ))}
              </select>
            </div>

            {selectedId && (
              <button
                type="button"
                disabled={isBusy}
                onClick={() => void regenerateMutation.mutateAsync(selectedId)}
                className="px-2.5 py-1.5 rounded-lg border border-slate-300 dark:border-slate-700 text-xs font-semibold inline-flex items-center gap-1 cursor-pointer disabled:opacity-50"
              >
                <RefreshCw className="w-3.5 h-3.5" /> Regenerate
              </button>
            )}
          </div>

          {/* Messages */}
          <div className="flex-1 overflow-y-auto p-4 space-y-4">
            {!activeConv ? (
              <div className="h-full flex flex-col items-center justify-center text-center py-12 space-y-2">
                <Sparkles className="w-8 h-8 text-cyan-500" />
                <p className="text-sm font-semibold text-slate-900 dark:text-white">
                  Ask an academic question or attach a problem image/PDF.
                </p>
              </div>
            ) : (
              activeConv.messages.map((m) => (
                <div
                  key={m.id}
                  className={`flex ${m.role === "USER" ? "justify-end" : "justify-start"}`}
                >
                  <div
                    className={`max-w-[85%] rounded-2xl px-4 py-3 text-sm whitespace-pre-wrap ${
                      m.role === "USER"
                        ? "bg-cyan-600 text-white"
                        : "bg-slate-100 dark:bg-slate-800 text-slate-900 dark:text-slate-100 border border-slate-200 dark:border-slate-700"
                    }`}
                  >
                    {m.attachmentName && (
                      <div className="text-[11px] opacity-80 mb-1 font-mono">
                        Attachment: {m.attachmentName}
                      </div>
                    )}
                    {m.content}
                  </div>
                </div>
              ))
            )}
            {isBusy && (
              <div className="text-xs text-cyan-600 dark:text-cyan-400 animate-pulse">
                Generating step-by-step explanation...
              </div>
            )}
          </div>

          {errorMsg && (
            <div className="mx-4 mb-2 rounded-lg bg-rose-500/10 border border-rose-500/30 px-3 py-2 text-xs text-rose-600 dark:text-rose-300">
              {errorMsg}
            </div>
          )}

          {/* Composer */}
          <form
            onSubmit={handleSubmit}
            className="border-t border-slate-200 dark:border-slate-800 p-3 space-y-2"
          >
            {attachment && (
              <div className="inline-flex items-center gap-2 rounded-lg bg-cyan-500/10 px-2.5 py-1 text-xs text-cyan-700 dark:text-cyan-300">
                <Paperclip className="w-3.5 h-3.5" />
                <span>{attachment.name}</span>
                <button
                  type="button"
                  onClick={() => setAttachment(null)}
                  className="cursor-pointer"
                >
                  <X className="w-3.5 h-3.5" />
                </button>
              </div>
            )}
            <div className="flex items-end gap-2">
              <input
                ref={fileInputRef}
                type="file"
                accept="image/*,application/pdf"
                onChange={handleFileSelect}
                className="hidden"
              />
              <button
                type="button"
                onClick={() => fileInputRef.current?.click()}
                className="p-2.5 rounded-lg border border-slate-300 dark:border-slate-700 hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-600 dark:text-slate-300 cursor-pointer"
                title="Attach Image or PDF"
              >
                <Paperclip className="w-4 h-4" />
              </button>
              <textarea
                rows={2}
                value={question}
                onChange={(e) => setQuestion(e.target.value)}
                placeholder="Type your doubt here..."
                className="flex-1 rounded-lg border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-950 px-3 py-2 text-sm resize-none"
              />
              <button
                type="submit"
                disabled={isBusy || !question.trim()}
                className="px-4 py-2.5 rounded-lg bg-cyan-600 hover:bg-cyan-500 text-white text-sm font-semibold inline-flex items-center gap-1.5 cursor-pointer disabled:opacity-50"
              >
                <Send className="w-4 h-4" /> Send
              </button>
            </div>
          </form>
        </div>
      </div>
    </RolePanelShell>
  );
}
