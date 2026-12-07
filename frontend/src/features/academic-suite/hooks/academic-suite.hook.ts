'use client';

import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { queryKeys } from '@/lib/query-keys';
import { academicSuiteService } from '../services/academic-suite.service';

export function useStudentPerformanceQuery(filters?: {
  courseId?: string;
  from?: string;
  to?: string;
}) {
  return useQuery({
    queryKey: queryKeys.dashboards.studentPerformance(filters),
    queryFn: () => academicSuiteService.getStudentPerformance(filters),
  });
}

// AI Doubts
export function useAiTutorStatusQuery() {
  return useQuery({
    queryKey: queryKeys.aiDoubts.status(),
    queryFn: academicSuiteService.getAiTutorStatus,
  });
}

export function useAiConversationsQuery(filters?: { courseId?: string; subjectId?: string }) {
  return useQuery({
    queryKey: queryKeys.aiDoubts.conversations(filters),
    queryFn: () => academicSuiteService.listAiConversations(filters),
  });
}

export function useAiConversationDetailQuery(conversationId: string) {
  return useQuery({
    queryKey: queryKeys.aiDoubts.detail(conversationId),
    queryFn: () => academicSuiteService.getAiConversation(conversationId),
    enabled: Boolean(conversationId),
  });
}

export function useCreateAiConversationMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: academicSuiteService.createAiConversation,
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.aiDoubts.all });
    },
  });
}

export function useSendAiMessageMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({
      conversationId,
      payload,
    }: {
      conversationId: string;
      payload: Parameters<typeof academicSuiteService.sendAiMessage>[1];
    }) => academicSuiteService.sendAiMessage(conversationId, payload),
    onSuccess: (_d, vars) => {
      void qc.invalidateQueries({ queryKey: queryKeys.aiDoubts.detail(vars.conversationId) });
      void qc.invalidateQueries({ queryKey: queryKeys.aiDoubts.conversations() });
    },
  });
}

export function useRegenerateAiReplyMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (conversationId: string) =>
      academicSuiteService.regenerateAiReply(conversationId),
    onSuccess: (_d, conversationId) => {
      void qc.invalidateQueries({ queryKey: queryKeys.aiDoubts.detail(conversationId) });
    },
  });
}

export function useDeleteAiConversationMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (conversationId: string) =>
      academicSuiteService.deleteAiConversation(conversationId),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.aiDoubts.all });
    },
  });
}

// PDF Download Library
export function useMaterialsLibraryQuery(filters?: {
  courseId?: string;
  subjectId?: string;
  category?: string;
  search?: string;
  sort?: string;
  pdfOnly?: boolean;
}) {
  return useQuery({
    queryKey: queryKeys.courses.materialsLibrary(filters),
    queryFn: () => academicSuiteService.listMaterialsLibrary(filters),
  });
}

// Master Data
export function useSubjectsQuery(filters?: { courseId?: string }) {
  return useQuery({
    queryKey: queryKeys.masterData.subjects(filters),
    queryFn: () => academicSuiteService.listSubjects(filters),
  });
}

export function useCreateSubjectMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: academicSuiteService.createSubject,
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.masterData.all });
    },
  });
}

export function useDeleteSubjectMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: academicSuiteService.deleteSubject,
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.masterData.all });
    },
  });
}

export function useChaptersQuery(subjectId: string) {
  return useQuery({
    queryKey: queryKeys.masterData.chapters(subjectId),
    queryFn: () => academicSuiteService.listChapters(subjectId),
    enabled: Boolean(subjectId),
  });
}

export function useCreateChapterMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ subjectId, title, orderIndex }: { subjectId: string; title: string; orderIndex?: number }) =>
      academicSuiteService.createChapter(subjectId, { title, orderIndex }),
    onSuccess: (_d, vars) => {
      void qc.invalidateQueries({ queryKey: queryKeys.masterData.chapters(vars.subjectId) });
      void qc.invalidateQueries({ queryKey: queryKeys.masterData.subjects() });
    },
  });
}

export function useTopicsQuery(chapterId: string) {
  return useQuery({
    queryKey: queryKeys.masterData.topics(chapterId),
    queryFn: () => academicSuiteService.listTopics(chapterId),
    enabled: Boolean(chapterId),
  });
}

export function useCreateTopicMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ chapterId, title, orderIndex }: { chapterId: string; title: string; orderIndex?: number }) =>
      academicSuiteService.createTopic(chapterId, { title, orderIndex }),
    onSuccess: (_d, vars) => {
      void qc.invalidateQueries({ queryKey: queryKeys.masterData.topics(vars.chapterId) });
    },
  });
}

// Academic Live Doubts
export function useDoubtsQuery(filters?: {
  status?: string;
  courseId?: string;
  subjectId?: string;
}) {
  return useQuery({
    queryKey: queryKeys.doubts.list(filters),
    queryFn: () => academicSuiteService.listDoubts(filters),
  });
}

export function useDoubtStatsQuery() {
  return useQuery({
    queryKey: queryKeys.doubts.stats(),
    queryFn: academicSuiteService.getDoubtStats,
  });
}

export function useCreateDoubtMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: academicSuiteService.createDoubt,
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.doubts.all });
    },
  });
}

export function useReplyToDoubtMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ doubtId, body }: { doubtId: string; body: string }) =>
      academicSuiteService.replyToDoubt(doubtId, { body }),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.doubts.all });
    },
  });
}

export function useUpdateDoubtMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({
      doubtId,
      payload,
    }: {
      doubtId: string;
      payload: Parameters<typeof academicSuiteService.updateDoubt>[1];
    }) => academicSuiteService.updateDoubt(doubtId, payload),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.doubts.all });
    },
  });
}

// Question Bank
export function useQuestionBankQuery(filters?: {
  courseId?: string;
  subjectId?: string;
  chapterId?: string;
  questionType?: string;
  difficulty?: string;
  search?: string;
}) {
  return useQuery({
    queryKey: queryKeys.questionBank.list(filters),
    queryFn: () => academicSuiteService.listQuestionBank(filters),
  });
}

export function useCreateQuestionBankMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: academicSuiteService.createQuestionBankItem,
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.questionBank.all });
    },
  });
}

export function useBulkImportQuestionsMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: academicSuiteService.bulkImportQuestions,
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.questionBank.all });
    },
  });
}

export function useDeleteQuestionBankMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: academicSuiteService.deleteQuestionBankItem,
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.questionBank.all });
    },
  });
}

// Lesson Planner
export function useLessonPlansQuery(filters?: { courseId?: string; status?: string }) {
  return useQuery({
    queryKey: queryKeys.lessonPlanner.list(filters),
    queryFn: () => academicSuiteService.listLessonPlans(filters),
  });
}

export function useCreateLessonPlanMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: academicSuiteService.createLessonPlan,
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.lessonPlanner.all });
    },
  });
}

export function useUpdateLessonPlanMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({
      planId,
      payload,
    }: {
      planId: string;
      payload: Parameters<typeof academicSuiteService.updateLessonPlan>[1];
    }) => academicSuiteService.updateLessonPlan(planId, payload),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.lessonPlanner.all });
    },
  });
}

export function useDeleteLessonPlanMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: academicSuiteService.deleteLessonPlan,
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.lessonPlanner.all });
    },
  });
}

// Announcements & Dismiss
export function useAnnouncementsQuery(filters?: { scope?: string; courseId?: string }) {
  return useQuery({
    queryKey: queryKeys.operations.announcements(filters),
    queryFn: () => academicSuiteService.listAnnouncements(filters),
  });
}

export function useCreateAnnouncementMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: academicSuiteService.createAnnouncement,
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.operations.announcements() });
      void qc.invalidateQueries({ queryKey: queryKeys.operations.notifications() });
    },
  });
}

export function useDeleteAnnouncementMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: academicSuiteService.deleteAnnouncement,
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.operations.announcements() });
    },
  });
}

export function useDismissNotificationMutation() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: academicSuiteService.dismissNotification,
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.operations.notifications() });
    },
  });
}
