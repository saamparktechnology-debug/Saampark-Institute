import { z } from 'zod';
import { Request, Response, Router } from 'express';
import { BankQuestionType, Prisma, QuestionDifficulty } from '@prisma/client';
import { prisma } from '../../config/prisma';
import { AuthenticatedActor } from '../../types/express';
import { ApiError } from '../../utils/ApiError';
import { apiResponse } from '../../utils/apiResponse';
import { catchAsync } from '../../utils/catchAsync';
import {
  assertCourseAccessScope,
  authenticate,
  authorizeRoles,
} from '../../middlewares/auth.middleware';
import { validateRequest } from '../../middlewares/validate.middleware';

export const createQuestionSchema = z.object({
  courseId: z.string().uuid(),
  subjectId: z.string().uuid().optional().nullable(),
  chapterId: z.string().uuid().optional().nullable(),
  topicId: z.string().uuid().optional().nullable(),
  questionType: z
    .enum([
      'MCQ',
      'MULTI_SELECT',
      'TRUE_FALSE',
      'SHORT_ANSWER',
      'LONG_ANSWER',
      'FILL_IN_BLANKS',
      'NUMERICAL',
    ])
    .default('MCQ'),
  difficulty: z.enum(['EASY', 'MEDIUM', 'HARD']).default('MEDIUM'),
  prompt: z.string().trim().min(5).max(4000),
  options: z.array(z.string().trim().min(1)).optional().default([]),
  correctAnswer: z.union([z.string(), z.array(z.string()), z.number(), z.boolean()]),
  explanation: z.string().trim().max(4000).optional().nullable(),
  marks: z.number().positive().default(1),
  negativeMarks: z.number().min(0).default(0),
  referenceMaterialId: z.string().uuid().optional().nullable(),
  tags: z.array(z.string().trim().min(1).max(40)).optional().default([]),
});

export const createQuestionValidation = { body: createQuestionSchema };

export const bulkImportQuestionsValidation = {
  body: z.object({
    questions: z.array(createQuestionSchema).min(1).max(200),
  }),
};

export const updateQuestionValidation = {
  params: z.object({ questionId: z.string().uuid() }),
  body: createQuestionSchema.partial(),
};

export class QuestionBankService {
  /**
   * Lists questions strictly scoped to Teacher's assigned courses (or all for Admin).
   * Students are NEVER allowed to query the Question Bank directly (protects correct answers).
   */
  static async listQuestions(actor: AuthenticatedActor, rawQuery: Record<string, unknown>) {
    if (actor.role !== 'ADMIN' && actor.role !== 'TEACHER') {
      throw ApiError.forbidden('Question Bank access is restricted to Teachers and Administrators.');
    }

    const where: Prisma.QuestionBankItemWhereInput = { isArchived: false };

    if (actor.role === 'TEACHER') {
      where.course = {
        teacherAssignments: { some: { teacherId: actor.id, status: 'ACTIVE' } },
      };
    }

    if (typeof rawQuery.courseId === 'string' && rawQuery.courseId) {
      where.courseId = rawQuery.courseId;
    }
    if (typeof rawQuery.subjectId === 'string' && rawQuery.subjectId) {
      where.subjectId = rawQuery.subjectId;
    }
    if (typeof rawQuery.chapterId === 'string' && rawQuery.chapterId) {
      where.chapterId = rawQuery.chapterId;
    }
    if (typeof rawQuery.topicId === 'string' && rawQuery.topicId) {
      where.topicId = rawQuery.topicId;
    }
    if (typeof rawQuery.difficulty === 'string' && rawQuery.difficulty) {
      where.difficulty = rawQuery.difficulty as QuestionDifficulty;
    }
    if (typeof rawQuery.questionType === 'string' && rawQuery.questionType) {
      where.questionType = rawQuery.questionType as BankQuestionType;
    }
    if (typeof rawQuery.search === 'string' && rawQuery.search.trim()) {
      where.prompt = { contains: rawQuery.search.trim() };
    }

    const rows = await prisma.questionBankItem.findMany({
      where,
      include: {
        course: { select: { id: true, code: true, title: true } },
        subject: { select: { id: true, name: true, code: true } },
        chapter: { select: { id: true, title: true } },
        topic: { select: { id: true, title: true } },
      },
      orderBy: { createdAt: 'desc' },
      take: 250,
    });

    return rows.map((q) => ({
      id: q.id,
      courseId: q.courseId,
      courseCode: q.course.code,
      courseTitle: q.course.title,
      subjectId: q.subjectId,
      subjectName: q.subject?.name || null,
      chapterId: q.chapterId,
      chapterTitle: q.chapter?.title || null,
      topicId: q.topicId,
      topicTitle: q.topic?.title || null,
      questionType: q.questionType,
      difficulty: q.difficulty,
      prompt: q.prompt,
      options: q.optionsJson ? (JSON.parse(q.optionsJson) as string[]) : [],
      correctAnswer: JSON.parse(q.correctAnswerJson),
      explanation: q.explanation,
      marks: q.marks.toFixed(2),
      negativeMarks: q.negativeMarks.toFixed(2),
      referenceMaterialId: q.referenceMaterialId,
      tags: q.tagsJson ? (JSON.parse(q.tagsJson) as string[]) : [],
      isLockedInExam: q.isLockedInExam,
      createdAt: q.createdAt.toISOString(),
    }));
  }

  static async createQuestion(
    actor: AuthenticatedActor,
    payload: z.infer<typeof createQuestionSchema>
  ) {
    await assertCourseAccessScope(actor, payload.courseId);

    return prisma.questionBankItem.create({
      data: {
        courseId: payload.courseId,
        subjectId: payload.subjectId || null,
        chapterId: payload.chapterId || null,
        topicId: payload.topicId || null,
        questionType: payload.questionType,
        difficulty: payload.difficulty,
        prompt: payload.prompt,
        optionsJson: JSON.stringify(payload.options || []),
        correctAnswerJson: JSON.stringify(payload.correctAnswer),
        explanation: payload.explanation || null,
        marks: new Prisma.Decimal(payload.marks.toFixed(2)),
        negativeMarks: new Prisma.Decimal(payload.negativeMarks.toFixed(2)),
        referenceMaterialId: payload.referenceMaterialId || null,
        tagsJson: JSON.stringify(payload.tags || []),
        createdById: actor.id,
      },
    });
  }

  static async bulkImport(
    actor: AuthenticatedActor,
    questions: Array<z.infer<typeof createQuestionSchema>>
  ) {
    const uniqueCourseIds = Array.from(new Set(questions.map((q) => q.courseId)));
    for (const cid of uniqueCourseIds) {
      await assertCourseAccessScope(actor, cid);
    }

    const created = await prisma.$transaction(
      questions.map((q) =>
        prisma.questionBankItem.create({
          data: {
            courseId: q.courseId,
            subjectId: q.subjectId || null,
            chapterId: q.chapterId || null,
            topicId: q.topicId || null,
            questionType: q.questionType,
            difficulty: q.difficulty,
            prompt: q.prompt,
            optionsJson: JSON.stringify(q.options || []),
            correctAnswerJson: JSON.stringify(q.correctAnswer),
            explanation: q.explanation || null,
            marks: new Prisma.Decimal(q.marks.toFixed(2)),
            negativeMarks: new Prisma.Decimal(q.negativeMarks.toFixed(2)),
            tagsJson: JSON.stringify(q.tags || []),
            createdById: actor.id,
          },
        })
      )
    );

    return { importedCount: created.length };
  }

  static async updateQuestion(
    actor: AuthenticatedActor,
    questionId: string,
    payload: Partial<z.infer<typeof createQuestionSchema>>
  ) {
    const existing = await prisma.questionBankItem.findUnique({ where: { id: questionId } });
    if (!existing) throw ApiError.notFound('Question not found.');
    await assertCourseAccessScope(actor, existing.courseId);

    if (existing.isLockedInExam) {
      throw ApiError.unprocessable(
        'This question is locked because it is already referenced by a published examination.'
      );
    }

    return prisma.questionBankItem.update({
      where: { id: questionId },
      data: {
        subjectId: payload.subjectId,
        chapterId: payload.chapterId,
        topicId: payload.topicId,
        questionType: payload.questionType,
        difficulty: payload.difficulty,
        prompt: payload.prompt,
        optionsJson: payload.options ? JSON.stringify(payload.options) : undefined,
        correctAnswerJson:
          payload.correctAnswer !== undefined
            ? JSON.stringify(payload.correctAnswer)
            : undefined,
        explanation: payload.explanation,
        marks:
          payload.marks !== undefined
            ? new Prisma.Decimal(payload.marks.toFixed(2))
            : undefined,
        negativeMarks:
          payload.negativeMarks !== undefined
            ? new Prisma.Decimal(payload.negativeMarks.toFixed(2))
            : undefined,
        tagsJson: payload.tags ? JSON.stringify(payload.tags) : undefined,
      },
    });
  }

  static async deleteQuestion(actor: AuthenticatedActor, questionId: string) {
    const existing = await prisma.questionBankItem.findUnique({ where: { id: questionId } });
    if (!existing) throw ApiError.notFound('Question not found.');
    await assertCourseAccessScope(actor, existing.courseId);

    if (existing.isLockedInExam) {
      await prisma.questionBankItem.update({
        where: { id: questionId },
        data: { isArchived: true },
      });
      return { archived: true, id: questionId };
    }

    await prisma.questionBankItem.delete({ where: { id: questionId } });
    return { deleted: true, id: questionId };
  }
}

export class QuestionBankController {
  static list = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const items = await QuestionBankService.listQuestions(
      req.user,
      req.query as Record<string, unknown>
    );
    return apiResponse(res, 200, 'Question bank retrieved', items);
  });

  static create = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const created = await QuestionBankService.createQuestion(req.user, req.body);
    return apiResponse(res, 201, 'Question added to bank', created);
  });

  static bulkImport = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const result = await QuestionBankService.bulkImport(req.user, req.body.questions);
    return apiResponse(res, 201, 'Questions bulk imported', result);
  });

  static update = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const updated = await QuestionBankService.updateQuestion(
      req.user,
      String(req.params.questionId),
      req.body
    );
    return apiResponse(res, 200, 'Question updated', updated);
  });

  static remove = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const result = await QuestionBankService.deleteQuestion(
      req.user,
      String(req.params.questionId)
    );
    return apiResponse(res, 200, 'Question removed', result);
  });
}

export const questionBankRouter = Router();
questionBankRouter.use(authenticate);
questionBankRouter.use(authorizeRoles('ADMIN', 'TEACHER'));

questionBankRouter.get('/', QuestionBankController.list);
questionBankRouter.post(
  '/',
  validateRequest(createQuestionValidation),
  QuestionBankController.create
);
questionBankRouter.post(
  '/bulk-import',
  validateRequest(bulkImportQuestionsValidation),
  QuestionBankController.bulkImport
);
questionBankRouter.patch(
  '/:questionId',
  validateRequest(updateQuestionValidation),
  QuestionBankController.update
);
questionBankRouter.delete('/:questionId', QuestionBankController.remove);
