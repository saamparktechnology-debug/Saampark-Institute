import { z } from 'zod';
import { MaterialCategoryType } from './materials.types';

export const MATERIAL_CATEGORIES: readonly MaterialCategoryType[] = [
  'COURSE_NOTES',
  'SUBJECT_NOTES',
  'STUDY_MATERIALS',
  'ASSIGNMENTS',
  'PYQ',
  'QUESTION_PAPERS',
  'EXAM_PAPERS',
  'ANSWER_KEYS',
  'PRACTICE_SETS',
  'IMPORTANT_DOCUMENTS',
  'CIRCULARS',
] as const;

const LEGACY_CATEGORY_MAP: Record<string, MaterialCategoryType> = {
  NOTES: 'COURSE_NOTES',
  SYLLABUS: 'IMPORTANT_DOCUMENTS',
  WORKSHEET: 'PRACTICE_SETS',
  ASSIGNMENT_SHEET: 'ASSIGNMENTS',
  QUESTION_PAPER: 'QUESTION_PAPERS',
  SAMPLE_PAPER: 'PYQ',
  FORMULA_SHEET: 'SUBJECT_NOTES',
  REVISION_GUIDE: 'STUDY_MATERIALS',
  SLIDES: 'COURSE_NOTES',
  REFERENCE_BOOK: 'STUDY_MATERIALS',
  OTHER: 'STUDY_MATERIALS',
};

const VALID_CATEGORY_SET = new Set<string>(MATERIAL_CATEGORIES);

export function normalizeMaterialCategory(raw?: string | null): MaterialCategoryType {
  if (!raw) return 'STUDY_MATERIALS';
  const upper = raw.trim().toUpperCase();
  if (VALID_CATEGORY_SET.has(upper)) {
    return upper as MaterialCategoryType;
  }
  return LEGACY_CATEGORY_MAP[upper] || 'STUDY_MATERIALS';
}

export const createMaterialValidation = {
  params: z.object({
    courseId: z.string().uuid('Valid courseId UUID is required'),
  }),
  body: z.object({
    lessonId: z.string().uuid().optional().nullable(),
    subjectId: z.string().uuid().optional().nullable(),
    category: z
      .string()
      .trim()
      .optional()
      .transform((val) => normalizeMaterialCategory(val)),
    title: z.string().trim().min(2).max(200),
    description: z.string().trim().max(1000).optional(),
    fileName: z.string().trim().min(1).max(255),
    mimeType: z.string().trim().min(3).max(120),
    sizeBytes: z.number().int().positive().max(50 * 1024 * 1024),
    fileBase64: z.string().optional().nullable(),
  }),
};

export const listCourseMaterialsValidation = {
  params: z.object({
    courseId: z.string().uuid('Valid courseId UUID is required'),
  }),
};

export const downloadMaterialValidation = {
  params: z.object({
    materialId: z.string().uuid('Valid materialId UUID is required'),
  }),
};
