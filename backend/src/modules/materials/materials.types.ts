export type MaterialCategoryType =
  | 'COURSE_NOTES'
  | 'SUBJECT_NOTES'
  | 'STUDY_MATERIALS'
  | 'ASSIGNMENTS'
  | 'PYQ'
  | 'QUESTION_PAPERS'
  | 'EXAM_PAPERS'
  | 'ANSWER_KEYS'
  | 'PRACTICE_SETS'
  | 'IMPORTANT_DOCUMENTS'
  | 'CIRCULARS';

export interface CourseMaterialDto {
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

export interface MaterialDownloadPayloadDto {
  id: string;
  courseId: string;
  courseCode: string;
  courseTitle: string;
  title: string;
  description: string | null;
  fileName: string;
  mimeType: string;
  sizeBytes: number;
  fileBase64: string | null;
  studyGuideText: string;
  downloadedAt: string;
}
