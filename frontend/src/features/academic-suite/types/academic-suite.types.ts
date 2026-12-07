export interface StudentPerformanceAnalytics {
  filters: {
    courseId: string | null;
    from: string | null;
    to: string | null;
  };
  kpis: {
    overallScorePercent: number;
    attendancePercent: number;
    assignmentCompletionPercent: number;
    examAveragePercent: number;
    coursesEnrolled: number;
    averageCourseProgressPercent: number;
    studyHoursLogged: number;
    pendingAssignmentsCount: number;
  };
  courseBreakdown: Array<{
    courseId: string;
    courseCode: string;
    courseTitle: string;
    enrollmentStatus: string;
    progressPercent: number;
    attendancePercent: number;
    assignmentScorePercent: number | null;
    examScorePercent: number | null;
    submittedAssignments: number;
    totalAssignments: number;
    examsTaken: number;
  }>;
  examTrend: Array<{
    attemptId: string;
    examId: string;
    examTitle: string;
    courseCode: string;
    score: number;
    totalMarks: number;
    percentage: number;
    passed: boolean;
    submittedAt: string;
  }>;
  assignmentBreakdown: Array<{
    assignmentId: string;
    title: string;
    courseCode: string;
    dueAt: string;
    maxMarks: number;
    status: string;
    marksAwarded: number | null;
    percentage: number | null;
  }>;
  attendanceSummary: {
    present: number;
    late: number;
    absent: number;
    excused: number;
    totalSessions: number;
    monthlyTrend: Array<{
      month: string;
      present: number;
      total: number;
      percentage: number;
    }>;
  };
  weakAreas: Array<{
    areaType: 'COURSE' | 'EXAM' | 'ATTENDANCE';
    label: string;
    courseCode: string;
    metricValue: number;
    threshold: number;
    recommendation: string;
  }>;
}

export interface AiTutorStatus {
  configured: boolean;
  provider: string;
  model: string;
  hourlyLimit: number;
}

export interface AiDoubtConversation {
  id: string;
  title: string;
  courseId: string | null;
  courseCode?: string | null;
  courseTitle?: string | null;
  subjectId: string | null;
  subjectName?: string | null;
  messageCount?: number;
  createdAt: string;
  updatedAt: string;
}

export interface AiDoubtMessage {
  id: string;
  role: 'USER' | 'ASSISTANT';
  content: string;
  attachmentName?: string | null;
  attachmentMime?: string | null;
  modelName?: string | null;
  createdAt: string;
}

export interface AiDoubtConversationDetail extends AiDoubtConversation {
  messages: AiDoubtMessage[];
}

export type MaterialCategoryType =
  | 'NOTES'
  | 'SYLLABUS'
  | 'WORKSHEET'
  | 'ASSIGNMENT_SHEET'
  | 'QUESTION_PAPER'
  | 'SAMPLE_PAPER'
  | 'FORMULA_SHEET'
  | 'REVISION_GUIDE'
  | 'SLIDES'
  | 'REFERENCE_BOOK'
  | 'OTHER';

export interface AccessibleMaterialItem {
  id: string;
  courseId: string;
  courseCode?: string;
  courseTitle?: string;
  lessonId: string | null;
  subjectId: string | null;
  subjectName: string | null;
  category: MaterialCategoryType;
  title: string;
  description: string | null;
  fileName: string;
  mimeType: string;
  sizeBytes: number;
  storageProvider: string;
  uploadedById: string;
  signedDownloadUrl: string;
  previewUrl: string;
  createdAt: string;
}

export interface SubjectItem {
  id: string;
  courseId: string | null;
  courseCode?: string | null;
  courseTitle?: string | null;
  name: string;
  code: string;
  description: string | null;
  scope: 'INSTITUTE' | 'TEACHER';
  createdById: string;
  chapterCount?: number;
  createdAt: string;
}

export interface ChapterItem {
  id: string;
  subjectId: string;
  title: string;
  orderIndex: number;
  scope: 'INSTITUTE' | 'TEACHER';
  topicCount?: number;
}

export interface TopicItem {
  id: string;
  chapterId: string;
  title: string;
  orderIndex: number;
  scope: 'INSTITUTE' | 'TEACHER';
}

export type AcademicDoubtStatus =
  | 'PENDING'
  | 'ASSIGNED'
  | 'IN_PROGRESS'
  | 'ANSWERED'
  | 'RESOLVED';

export interface AcademicDoubtMessage {
  id: string;
  senderId: string;
  senderName: string;
  senderRole: string;
  body: string;
  attachmentName?: string | null;
  createdAt: string;
}

export interface AcademicDoubtItem {
  id: string;
  title: string;
  description: string;
  status: AcademicDoubtStatus;
  priority: 'LOW' | 'NORMAL' | 'HIGH' | 'URGENT';
  courseId: string;
  courseCode: string;
  courseTitle: string;
  subjectId: string | null;
  subjectName: string | null;
  studentId: string;
  studentName: string;
  assignedTeacherId: string | null;
  assignedTeacherName: string | null;
  createdAt: string;
  updatedAt: string;
  messages: AcademicDoubtMessage[];
}

export interface DoubtQueueStats {
  total: number;
  pending: number;
  assigned: number;
  inProgress: number;
  answered: number;
  resolved: number;
}

export type BankQuestionType =
  | 'MCQ_SINGLE'
  | 'MCQ_MULTI'
  | 'TRUE_FALSE'
  | 'FILL_BLANK'
  | 'SHORT_ANSWER'
  | 'LONG_ANSWER'
  | 'NUMERICAL';

export interface QuestionBankItemDto {
  id: string;
  courseId: string | null;
  courseCode?: string | null;
  subjectId: string | null;
  subjectName?: string | null;
  chapterId: string | null;
  chapterTitle?: string | null;
  topicId: string | null;
  topicTitle?: string | null;
  questionType: BankQuestionType;
  difficulty: 'EASY' | 'MEDIUM' | 'HARD';
  prompt: string;
  options: string[];
  correctAnswer: string;
  explanation: string | null;
  marks: number;
  negativeMarks: number;
  tags: string[];
  isLockedInExam: boolean;
  createdAt: string;
}

export type LessonPlanStatus = 'DRAFT' | 'PLANNED' | 'IN_PROGRESS' | 'COMPLETED' | 'ARCHIVED';

export interface LessonPlanDto {
  id: string;
  courseId: string;
  courseCode: string;
  courseTitle: string;
  subjectId: string | null;
  subjectName: string | null;
  chapterId: string | null;
  chapterTitle: string | null;
  teacherId: string;
  teacherName: string;
  title: string;
  objectives: string | null;
  materialsNotes: string | null;
  homeworkNotes: string | null;
  scheduledDate: string | null;
  durationMinutes: number;
  status: LessonPlanStatus;
  createdAt: string;
  updatedAt: string;
}

export interface AnnouncementItem {
  id: string;
  title: string;
  body: string;
  scope: 'GENERAL' | 'COURSE' | 'BATCH' | 'SUBJECT';
  courseId: string | null;
  courseCode: string | null;
  courseTitle: string | null;
  subjectId: string | null;
  subjectName: string | null;
  batchLabel: string | null;
  priority: 'LOW' | 'NORMAL' | 'HIGH' | 'URGENT';
  publishAt: string;
  createdById: string;
  createdByName: string;
  createdByRole: string;
  createdAt: string;
}
