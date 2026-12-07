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
