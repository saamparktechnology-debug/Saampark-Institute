import { z } from 'zod';
import { Request, Response, Router } from 'express';
import { LessonPlanStatus, Prisma } from '@prisma/client';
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

export const createLessonPlanSchema = z.object({
  courseId: z.string().uuid(),
  subjectId: z.string().uuid().optional().nullable(),
  chapterId: z.string().uuid().optional().nullable(),
  topicId: z.string().uuid().optional().nullable(),
  courseLessonId: z.string().uuid().optional().nullable(),
  title: z.string().trim().min(3).max(200),
  description: z.string().trim().max(2000).optional().nullable(),
  learningObjectives: z.string().trim().max(2000).optional().nullable(),
  plannedDate: z.string().min(10),
  estimatedMinutes: z.number().int().min(10).max(360).default(60),
  teachingMethod: z.string().trim().min(2).max(80).default('INTERACTIVE_LECTURE'),
  materialIds: z.array(z.string().uuid()).optional().default([]),
  assignmentId: z.string().uuid().optional().nullable(),
  status: z.enum(['DRAFT', 'PLANNED', 'IN_PROGRESS', 'COMPLETED', 'RESCHEDULED']).default('PLANNED'),
});

export const updateLessonPlanValidation = {
  params: z.object({ planId: z.string().uuid() }),
  body: createLessonPlanSchema.partial(),
};

export class LessonPlannerService {
  static async listLessonPlans(actor: AuthenticatedActor, rawQuery: Record<string, unknown>) {
    const where: Prisma.LessonPlanWhereInput = {};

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
    if (typeof rawQuery.status === 'string' && rawQuery.status) {
      where.status = rawQuery.status as LessonPlanStatus;
    }

    const rows = await prisma.lessonPlan.findMany({
      where,
      include: {
        course: { select: { id: true, code: true, title: true } },
        subject: { select: { id: true, name: true, code: true } },
        chapter: { select: { id: true, title: true } },
        topic: { select: { id: true, title: true } },
        teacher: { select: { id: true, fullName: true } },
      },
      orderBy: { plannedDate: 'asc' },
      take: 200,
    });

    return rows.map((lp) => ({
      id: lp.id,
      courseId: lp.courseId,
      courseCode: lp.course.code,
      courseTitle: lp.course.title,
      subjectId: lp.subjectId,
      subjectName: lp.subject?.name || null,
      chapterId: lp.chapterId,
      chapterTitle: lp.chapter?.title || null,
      topicId: lp.topicId,
      topicTitle: lp.topic?.title || null,
      teacherId: lp.teacherId,
      teacherName: lp.teacher.fullName,
      title: lp.title,
      description: lp.description,
      learningObjectives: lp.learningObjectives,
      plannedDate: lp.plannedDate.toISOString(),
      estimatedMinutes: lp.estimatedMinutes,
      teachingMethod: lp.teachingMethod,
      materialIds: lp.materialIdsJson ? (JSON.parse(lp.materialIdsJson) as string[]) : [],
      assignmentId: lp.assignmentId,
      status: lp.status,
      createdAt: lp.createdAt.toISOString(),
    }));
  }

  static async createLessonPlan(
    actor: AuthenticatedActor,
    payload: z.infer<typeof createLessonPlanSchema>
  ) {
    await assertCourseAccessScope(actor, payload.courseId);

    return prisma.lessonPlan.create({
      data: {
        courseId: payload.courseId,
        subjectId: payload.subjectId || null,
        chapterId: payload.chapterId || null,
        topicId: payload.topicId || null,
        courseLessonId: payload.courseLessonId || null,
        teacherId: actor.id,
        title: payload.title,
        description: payload.description || null,
        learningObjectives: payload.learningObjectives || null,
        plannedDate: new Date(payload.plannedDate),
        estimatedMinutes: payload.estimatedMinutes,
        teachingMethod: payload.teachingMethod,
        materialIdsJson: JSON.stringify(payload.materialIds || []),
        assignmentId: payload.assignmentId || null,
        status: payload.status,
      },
    });
  }

  static async updateLessonPlan(
    actor: AuthenticatedActor,
    planId: string,
    payload: Partial<z.infer<typeof createLessonPlanSchema>>
  ) {
    const existing = await prisma.lessonPlan.findUnique({ where: { id: planId } });
    if (!existing) throw ApiError.notFound('Lesson plan not found.');
    await assertCourseAccessScope(actor, existing.courseId);

    return prisma.lessonPlan.update({
      where: { id: planId },
      data: {
        subjectId: payload.subjectId,
        chapterId: payload.chapterId,
        topicId: payload.topicId,
        title: payload.title,
        description: payload.description,
        learningObjectives: payload.learningObjectives,
        plannedDate: payload.plannedDate ? new Date(payload.plannedDate) : undefined,
        estimatedMinutes: payload.estimatedMinutes,
        teachingMethod: payload.teachingMethod,
        materialIdsJson: payload.materialIds ? JSON.stringify(payload.materialIds) : undefined,
        assignmentId: payload.assignmentId,
        status: payload.status,
      },
    });
  }

  static async deleteLessonPlan(actor: AuthenticatedActor, planId: string) {
    const existing = await prisma.lessonPlan.findUnique({ where: { id: planId } });
    if (!existing) throw ApiError.notFound('Lesson plan not found.');
    await assertCourseAccessScope(actor, existing.courseId);

    if (existing.status !== 'DRAFT' && actor.role !== 'ADMIN') {
      throw ApiError.unprocessable(
        'Only DRAFT lesson plans can be deleted by teachers. Change status to RESCHEDULED or ask an Administrator.'
      );
    }

    await prisma.lessonPlan.delete({ where: { id: planId } });
    return { deleted: true, id: planId };
  }
}

export class LessonPlannerController {
  static list = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const items = await LessonPlannerService.listLessonPlans(
      req.user,
      req.query as Record<string, unknown>
    );
    return apiResponse(res, 200, 'Lesson plans retrieved', items);
  });

  static create = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const created = await LessonPlannerService.createLessonPlan(req.user, req.body);
    return apiResponse(res, 201, 'Lesson plan created', created);
  });

  static update = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const updated = await LessonPlannerService.updateLessonPlan(
      req.user,
      String(req.params.planId),
      req.body
    );
    return apiResponse(res, 200, 'Lesson plan updated', updated);
  });

  static remove = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const result = await LessonPlannerService.deleteLessonPlan(
      req.user,
      String(req.params.planId)
    );
    return apiResponse(res, 200, 'Lesson plan deleted', result);
  });
}

export const lessonPlannerRouter = Router();
lessonPlannerRouter.use(authenticate);
lessonPlannerRouter.use(authorizeRoles('ADMIN', 'TEACHER'));

lessonPlannerRouter.get('/', LessonPlannerController.list);
lessonPlannerRouter.post(
  '/',
  validateRequest({ body: createLessonPlanSchema }),
  LessonPlannerController.create
);
lessonPlannerRouter.patch(
  '/:planId',
  validateRequest(updateLessonPlanValidation),
  LessonPlannerController.update
);
lessonPlannerRouter.delete('/:planId', LessonPlannerController.remove);
