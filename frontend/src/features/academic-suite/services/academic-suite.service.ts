import { apiClient } from "@/lib/axios";
import { ApiEnvelope } from "@/features/auth/types/auth.types";
import {
  AcademicDoubtItem,
  AcademicDoubtStatus,
  AccessibleMaterialItem,
  AiDoubtConversation,
  AiDoubtConversationDetail,
  AiTutorStatus,
  AnnouncementItem,
  BankQuestionType,
  ChapterItem,
  DoubtQueueStats,
  LessonPlanDto,
  LessonPlanStatus,
  QuestionBankItemDto,
  StudentPerformanceAnalytics,
  SubjectItem,
  TopicItem,
} from "../types/academic-suite.types";

export const academicSuiteService = {
  // 1. Student Performance Analysis
  async getStudentPerformance(params?: {
    courseId?: string;
    from?: string;
    to?: string;
  }): Promise<StudentPerformanceAnalytics> {
    const res = await apiClient.get<ApiEnvelope<StudentPerformanceAnalytics>>(
      "/dashboards/student/performance",
      { params },
    );
    return res.data.data;
  },

  // 2. AI Doubt Solving
  async getAiTutorStatus(): Promise<AiTutorStatus> {
    const res =
      await apiClient.get<ApiEnvelope<AiTutorStatus>>("/ai-doubts/status");
    return res.data.data;
  },

  async listAiConversations(params?: {
    courseId?: string;
    subjectId?: string;
  }): Promise<AiDoubtConversation[]> {
    const res = await apiClient.get<ApiEnvelope<AiDoubtConversation[]>>(
      "/ai-doubts/conversations",
      { params },
    );
    return res.data.data;
  },

  async getAiConversation(
    conversationId: string,
  ): Promise<AiDoubtConversationDetail> {
    const res = await apiClient.get<ApiEnvelope<AiDoubtConversationDetail>>(
      `/ai-doubts/conversations/${conversationId}`,
    );
    return res.data.data;
  },

  async createAiConversation(payload: {
    title?: string;
    courseId?: string | null;
    subjectId?: string | null;
  }): Promise<AiDoubtConversationDetail> {
    const res = await apiClient.post<ApiEnvelope<AiDoubtConversationDetail>>(
      "/ai-doubts/conversations",
      payload,
    );
    return res.data.data;
  },

  async sendAiMessage(
    conversationId: string,
    payload: {
      question: string;
      attachment?: {
        fileName: string;
        mimeType: string;
        base64Data: string;
      } | null;
    },
  ): Promise<unknown> {
    const res = await apiClient.post<ApiEnvelope<unknown>>(
      `/ai-doubts/conversations/${conversationId}/messages`,
      payload,
    );
    return res.data.data;
  },

  async regenerateAiReply(
    conversationId: string,
  ): Promise<AiDoubtConversationDetail> {
    const res = await apiClient.post<ApiEnvelope<AiDoubtConversationDetail>>(
      `/ai-doubts/conversations/${conversationId}/regenerate`,
    );
    return res.data.data;
  },

  async deleteAiConversation(
    conversationId: string,
  ): Promise<{ deleted: boolean }> {
    const res = await apiClient.delete<ApiEnvelope<{ deleted: boolean }>>(
      `/ai-doubts/conversations/${conversationId}`,
    );
    return res.data.data;
  },

  // 3. PDF Download Library
  async listMaterialsLibrary(params?: {
    courseId?: string;
    subjectId?: string;
    category?: string;
    search?: string;
    sort?: string;
    pdfOnly?: boolean;
  }): Promise<AccessibleMaterialItem[]> {
    const res = await apiClient.get<ApiEnvelope<AccessibleMaterialItem[]>>(
      "/materials",
      {
        params,
      },
    );
    return res.data.data;
  },

  // 4. Master Data (Subjects / Chapters / Topics)
  async listSubjects(params?: { courseId?: string }): Promise<SubjectItem[]> {
    const res = await apiClient.get<ApiEnvelope<SubjectItem[]>>(
      "/master-data/subjects",
      {
        params,
      },
    );
    return res.data.data;
  },

  async createSubject(payload: {
    courseId?: string | null;
    name: string;
    code: string;
    description?: string;
  }): Promise<SubjectItem> {
    const res = await apiClient.post<ApiEnvelope<SubjectItem>>(
      "/master-data/subjects",
      payload,
    );
    return res.data.data;
  },

  async deleteSubject(subjectId: string): Promise<{ deleted: boolean }> {
    const res = await apiClient.delete<ApiEnvelope<{ deleted: boolean }>>(
      `/master-data/subjects/${subjectId}`,
    );
    return res.data.data;
  },

  async listChapters(subjectId: string): Promise<ChapterItem[]> {
    const res = await apiClient.get<ApiEnvelope<ChapterItem[]>>(
      `/master-data/subjects/${subjectId}/chapters`,
    );
    return res.data.data;
  },

  async createChapter(
    subjectId: string,
    payload: { title: string; orderIndex?: number },
  ): Promise<ChapterItem> {
    const res = await apiClient.post<ApiEnvelope<ChapterItem>>(
      `/master-data/subjects/${subjectId}/chapters`,
      payload,
    );
    return res.data.data;
  },

  async listTopics(chapterId: string): Promise<TopicItem[]> {
    const res = await apiClient.get<ApiEnvelope<TopicItem[]>>(
      `/master-data/chapters/${chapterId}/topics`,
    );
    return res.data.data;
  },

  async createTopic(
    chapterId: string,
    payload: { title: string; orderIndex?: number },
  ): Promise<TopicItem> {
    const res = await apiClient.post<ApiEnvelope<TopicItem>>(
      `/master-data/chapters/${chapterId}/topics`,
      payload,
    );
    return res.data.data;
  },

  // 5. Academic Live Doubts (Student + Teacher Queue)
  async listDoubts(params?: {
    status?: string;
    courseId?: string;
    subjectId?: string;
  }): Promise<AcademicDoubtItem[]> {
    const res = await apiClient.get<ApiEnvelope<AcademicDoubtItem[]>>(
      "/doubts",
      { params },
    );
    return res.data.data;
  },

  async getDoubtStats(): Promise<DoubtQueueStats> {
    const res =
      await apiClient.get<ApiEnvelope<DoubtQueueStats>>("/doubts/stats");
    return res.data.data;
  },

  async createDoubt(payload: {
    courseId: string;
    subjectId?: string | null;
    title: string;
    description: string;
    priority?: "LOW" | "NORMAL" | "HIGH" | "URGENT";
  }): Promise<AcademicDoubtItem> {
    const res = await apiClient.post<ApiEnvelope<AcademicDoubtItem>>(
      "/doubts",
      payload,
    );
    return res.data.data;
  },

  async replyToDoubt(
    doubtId: string,
    payload: { body: string },
  ): Promise<AcademicDoubtItem> {
    const res = await apiClient.post<ApiEnvelope<AcademicDoubtItem>>(
      `/doubts/${doubtId}/messages`,
      payload,
    );
    return res.data.data;
  },

  async updateDoubt(
    doubtId: string,
    payload: {
      status?: AcademicDoubtStatus;
      assignedTeacherId?: string | null;
    },
  ): Promise<AcademicDoubtItem> {
    const res = await apiClient.patch<ApiEnvelope<AcademicDoubtItem>>(
      `/doubts/${doubtId}`,
      payload,
    );
    return res.data.data;
  },

  // 6. All-Subject Question Bank
  async listQuestionBank(params?: {
    courseId?: string;
    subjectId?: string;
    chapterId?: string;
    questionType?: string;
    difficulty?: string;
    search?: string;
  }): Promise<QuestionBankItemDto[]> {
    const res = await apiClient.get<ApiEnvelope<QuestionBankItemDto[]>>(
      "/question-bank",
      {
        params,
      },
    );
    return res.data.data;
  },

  async createQuestionBankItem(payload: {
    courseId?: string | null;
    subjectId?: string | null;
    chapterId?: string | null;
    topicId?: string | null;
    questionType: BankQuestionType;
    difficulty: "EASY" | "MEDIUM" | "HARD";
    prompt: string;
    options?: string[];
    correctAnswer: string;
    explanation?: string;
    marks: number;
    negativeMarks?: number;
    tags?: string[];
  }): Promise<QuestionBankItemDto> {
    const res = await apiClient.post<ApiEnvelope<QuestionBankItemDto>>(
      "/question-bank",
      payload,
    );
    return res.data.data;
  },

  async bulkImportQuestions(payload: {
    items: Array<{
      courseId?: string | null;
      subjectId?: string | null;
      questionType: BankQuestionType;
      difficulty?: "EASY" | "MEDIUM" | "HARD";
      prompt: string;
      options?: string[];
      correctAnswer: string;
      explanation?: string;
      marks?: number;
    }>;
  }): Promise<{ importedCount: number }> {
    const res = await apiClient.post<ApiEnvelope<{ importedCount: number }>>(
      "/question-bank/bulk-import",
      payload,
    );
    return res.data.data;
  },

  async deleteQuestionBankItem(
    questionId: string,
  ): Promise<{ deleted: boolean }> {
    const res = await apiClient.delete<ApiEnvelope<{ deleted: boolean }>>(
      `/question-bank/${questionId}`,
    );
    return res.data.data;
  },

  // 7. Lesson Planner
  async listLessonPlans(params?: {
    courseId?: string;
    status?: string;
  }): Promise<LessonPlanDto[]> {
    const res = await apiClient.get<ApiEnvelope<LessonPlanDto[]>>(
      "/lesson-planner",
      { params },
    );
    return res.data.data;
  },

  async createLessonPlan(payload: {
    courseId: string;
    subjectId?: string | null;
    chapterId?: string | null;
    title: string;
    objectives?: string;
    materialsNotes?: string;
    homeworkNotes?: string;
    scheduledDate?: string | null;
    durationMinutes?: number;
    status?: LessonPlanStatus;
  }): Promise<LessonPlanDto> {
    const res = await apiClient.post<ApiEnvelope<LessonPlanDto>>(
      "/lesson-planner",
      payload,
    );
    return res.data.data;
  },

  async updateLessonPlan(
    planId: string,
    payload: {
      title?: string;
      objectives?: string | null;
      materialsNotes?: string | null;
      homeworkNotes?: string | null;
      scheduledDate?: string | null;
      durationMinutes?: number;
      status?: LessonPlanStatus;
    },
  ): Promise<LessonPlanDto> {
    const res = await apiClient.patch<ApiEnvelope<LessonPlanDto>>(
      `/lesson-planner/${planId}`,
      payload,
    );
    return res.data.data;
  },

  async deleteLessonPlan(planId: string): Promise<{ deleted: boolean }> {
    const res = await apiClient.delete<ApiEnvelope<{ deleted: boolean }>>(
      `/lesson-planner/${planId}`,
    );
    return res.data.data;
  },

  // 8. Announcements & Notification Dismiss
  async listAnnouncements(params?: {
    scope?: string;
    courseId?: string;
  }): Promise<AnnouncementItem[]> {
    const res = await apiClient.get<ApiEnvelope<AnnouncementItem[]>>(
      "/notifications/announcements",
      { params },
    );
    return res.data.data;
  },

  async createAnnouncement(payload: {
    title: string;
    body: string;
    scope: "GENERAL" | "COURSE" | "BATCH" | "SUBJECT";
    courseId?: string | null;
    subjectId?: string | null;
    batchLabel?: string | null;
    priority?: "LOW" | "NORMAL" | "HIGH" | "URGENT";
  }): Promise<AnnouncementItem> {
    const res = await apiClient.post<ApiEnvelope<AnnouncementItem>>(
      "/notifications/announcements",
      payload,
    );
    return res.data.data;
  },

  async deleteAnnouncement(
    announcementId: string,
  ): Promise<{ deleted: boolean }> {
    const res = await apiClient.delete<ApiEnvelope<{ deleted: boolean }>>(
      `/notifications/announcements/${announcementId}`,
    );
    return res.data.data;
  },

  async dismissNotification(notificationId: string): Promise<{ id: string }> {
    const res = await apiClient.delete<ApiEnvelope<{ id: string }>>(
      `/notifications/${notificationId}`,
    );
    return res.data.data;
  },
};
