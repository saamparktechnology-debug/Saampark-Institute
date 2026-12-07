import { z } from 'zod';
import { Request, Response, Router } from 'express';
import { Prisma } from '@prisma/client';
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

export const createSubjectValidation = {
  body: z.object({
    courseId: z.string().uuid(),
    name: z.string().trim().min(2).max(150),
    code: z.string().trim().min(2).max(32).toUpperCase(),
    description: z.string().trim().max(2000).optional().nullable(),
    syllabus: z.string().trim().max(8000).optional().nullable(),
  }),
};

export const updateSubjectValidation = {
  params: z.object({ subjectId: z.string().uuid() }),
  body: z.object({
    name: z.string().trim().min(2).max(150).optional(),
    description: z.string().trim().max(2000).optional().nullable(),
    syllabus: z.string().trim().max(8000).optional().nullable(),
    isArchived: z.boolean().optional(),
  }),
};

export const createChapterValidation = {
  body: z.object({
    subjectId: z.string().uuid(),
    title: z.string().trim().min(2).max(200),
    description: z.string().trim().max(2000).optional().nullable(),
    sortOrder: z.number().int().min(1).default(1),
  }),
};

export const createTopicValidation = {
  body: z.object({
    chapterId: z.string().uuid(),
    title: z.string().trim().min(2).max(200),
    learningObjectives: z.string().trim().max(2000).optional().nullable(),
    tags: z.array(z.string().trim().min(1).max(40)).optional().default([]),
  }),
};

export class MasterDataService {
  /**
   * Lists Course -> Subject -> Chapter -> Topic hierarchy scoped by role:
   * - ADMIN: All institute & teacher master data.
   * - TEACHER: Strictly subjects belonging to courses actively assigned to `actor.id`.
   * - STUDENT: Strictly non-archived subjects belonging to actively enrolled courses.
   */
  static async listSubjectsHierarchy(
    actor: AuthenticatedActor,
    rawQuery: Record<string, unknown>
  ) {
    const where: Prisma.SubjectWhereInput = {};

    if (actor.role === 'TEACHER') {
      where.course = {
        teacherAssignments: {
          some: { teacherId: actor.id, status: 'ACTIVE' },
        },
      };
    } else if (actor.role === 'STUDENT') {
      where.isArchived = false;
      where.course = {
        enrollments: {
          some: { studentId: actor.id, status: { in: ['ACTIVE', 'COMPLETED'] } },
        },
      };
    }

    if (typeof rawQuery.courseId === 'string' && rawQuery.courseId) {
      where.courseId = rawQuery.courseId;
    }
    if (typeof rawQuery.search === 'string' && rawQuery.search.trim()) {
      where.OR = [
        { name: { contains: rawQuery.search.trim() } },
        { code: { contains: rawQuery.search.trim() } },
      ];
    }

    const subjects = await prisma.subject.findMany({
      where,
      include: {
        course: { select: { id: true, code: true, title: true } },
        chapters: {
          where: actor.role === 'STUDENT' ? { isArchived: false } : undefined,
          orderBy: { sortOrder: 'asc' },
          include: {
            topics: {
              where: actor.role === 'STUDENT' ? { isArchived: false } : undefined,
              orderBy: { createdAt: 'asc' },
            },
          },
        },
        _count: {
          select: { questionBankItems: true, lessonPlans: true, materials: true },
        },
      },
      orderBy: { createdAt: 'asc' },
    });

    return subjects.map((sub) => ({
      id: sub.id,
      courseId: sub.courseId,
      courseCode: sub.course.code,
      courseTitle: sub.course.title,
      name: sub.name,
      code: sub.code,
      description: sub.description,
      syllabus: sub.syllabus,
      scope: sub.scope,
      isArchived: sub.isArchived,
      canEdit: actor.role === 'ADMIN' || sub.scope === 'TEACHER',
      counts: sub._count,
      chapters: sub.chapters.map((ch) => ({
        id: ch.id,
        subjectId: ch.subjectId,
        title: ch.title,
        description: ch.description,
        sortOrder: ch.sortOrder,
        scope: ch.scope,
        isArchived: ch.isArchived,
        canEdit: actor.role === 'ADMIN' || ch.scope === 'TEACHER',
        topics: ch.topics.map((tp) => ({
          id: tp.id,
          chapterId: tp.chapterId,
          title: tp.title,
          learningObjectives: tp.learningObjectives,
          tags: tp.tagsJson ? (JSON.parse(tp.tagsJson) as string[]) : [],
          scope: tp.scope,
          isArchived: tp.isArchived,
          canEdit: actor.role === 'ADMIN' || tp.scope === 'TEACHER',
        })),
      })),
    }));
  }

  static async createSubject(
    actor: AuthenticatedActor,
    payload: {
      courseId: string;
      name: string;
      code: string;
      description?: string | null;
      syllabus?: string | null;
    }
  ) {
    await assertCourseAccessScope(actor, payload.courseId);
    const scope = actor.role === 'ADMIN' ? 'INSTITUTE' : 'TEACHER';

    return prisma.$transaction(async (tx) => {
      const created = await tx.subject.create({
        data: {
          courseId: payload.courseId,
          name: payload.name,
          code: payload.code.toUpperCase(),
          description: payload.description || null,
          syllabus: payload.syllabus || null,
          scope,
          createdById: actor.id,
        },
      });

      await tx.auditLog.create({
        data: {
          actorUserId: actor.id,
          action: 'MASTER_DATA_SUBJECT_CREATED',
          entityType: 'Subject',
          entityId: created.id,
          afterDataJson: JSON.stringify({
            courseId: payload.courseId,
            name: created.name,
            code: created.code,
            scope,
          }),
        },
      });

      return created;
    });
  }

  static async updateSubject(
    actor: AuthenticatedActor,
    subjectId: string,
    payload: {
      name?: string;
      description?: string | null;
      syllabus?: string | null;
      isArchived?: boolean;
    }
  ) {
    const existing = await prisma.subject.findUnique({ where: { id: subjectId } });
    if (!existing) throw ApiError.notFound('Subject not found.');
    await assertCourseAccessScope(actor, existing.courseId);

    // Permission separation: Teachers cannot modify or archive INSTITUTE-level protected subjects
    if (actor.role !== 'ADMIN' && existing.scope === 'INSTITUTE') {
      throw ApiError.forbidden(
        'Institute-level subjects are protected and can only be modified by an Administrator.'
      );
    }

    return prisma.$transaction(async (tx) => {
      const updated = await tx.subject.update({
        where: { id: subjectId },
        data: payload,
      });

      await tx.auditLog.create({
        data: {
          actorUserId: actor.id,
          action: 'MASTER_DATA_SUBJECT_UPDATED',
          entityType: 'Subject',
          entityId: subjectId,
          afterDataJson: JSON.stringify(payload),
        },
      });

      return updated;
    });
  }

  static async createChapter(
    actor: AuthenticatedActor,
    payload: {
      subjectId: string;
      title: string;
      description?: string | null;
      sortOrder: number;
    }
  ) {
    const subject = await prisma.subject.findUnique({ where: { id: payload.subjectId } });
    if (!subject) throw ApiError.notFound('Subject not found.');
    await assertCourseAccessScope(actor, subject.courseId);

    const scope = actor.role === 'ADMIN' ? 'INSTITUTE' : 'TEACHER';
    return prisma.$transaction(async (tx) => {
      const ch = await tx.chapter.create({
        data: {
          subjectId: payload.subjectId,
          title: payload.title,
          description: payload.description || null,
          sortOrder: payload.sortOrder,
          scope,
          createdById: actor.id,
        },
      });

      await tx.auditLog.create({
        data: {
          actorUserId: actor.id,
          action: 'MASTER_DATA_CHAPTER_CREATED',
          entityType: 'Chapter',
          entityId: ch.id,
          afterDataJson: JSON.stringify({ subjectId: payload.subjectId, title: ch.title, scope }),
        },
      });

      return ch;
    });
  }

  static async createTopic(
    actor: AuthenticatedActor,
    payload: {
      chapterId: string;
      title: string;
      learningObjectives?: string | null;
      tags: string[];
    }
  ) {
    const chapter = await prisma.chapter.findUnique({
      where: { id: payload.chapterId },
      include: { subject: true },
    });
    if (!chapter) throw ApiError.notFound('Chapter not found.');
    await assertCourseAccessScope(actor, chapter.subject.courseId);

    const scope = actor.role === 'ADMIN' ? 'INSTITUTE' : 'TEACHER';
    return prisma.$transaction(async (tx) => {
      const tp = await tx.topic.create({
        data: {
          chapterId: payload.chapterId,
          title: payload.title,
          learningObjectives: payload.learningObjectives || null,
          tagsJson: JSON.stringify(payload.tags || []),
          scope,
          createdById: actor.id,
        },
      });

      await tx.auditLog.create({
        data: {
          actorUserId: actor.id,
          action: 'MASTER_DATA_TOPIC_CREATED',
          entityType: 'Topic',
          entityId: tp.id,
          afterDataJson: JSON.stringify({ chapterId: payload.chapterId, title: tp.title, scope }),
        },
      });

      return tp;
    });
  }
}

export class MasterDataController {
  static listSubjects = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const data = await MasterDataService.listSubjectsHierarchy(
      req.user,
      req.query as Record<string, unknown>
    );
    return apiResponse(res, 200, 'Academic master data retrieved', data);
  });

  static createSubject = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const created = await MasterDataService.createSubject(req.user, req.body);
    return apiResponse(res, 201, 'Subject created', created);
  });

  static updateSubject = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const updated = await MasterDataService.updateSubject(
      req.user,
      String(req.params.subjectId),
      req.body
    );
    return apiResponse(res, 200, 'Subject updated', updated);
  });

  static createChapter = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const created = await MasterDataService.createChapter(req.user, req.body);
    return apiResponse(res, 201, 'Chapter created', created);
  });

  static createTopic = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const created = await MasterDataService.createTopic(req.user, req.body);
    return apiResponse(res, 201, 'Topic created', created);
  });
}

export const masterDataRouter = Router();
masterDataRouter.use(authenticate);

masterDataRouter.get('/subjects', MasterDataController.listSubjects);
masterDataRouter.post(
  '/subjects',
  authorizeRoles('ADMIN', 'TEACHER'),
  validateRequest(createSubjectValidation),
  MasterDataController.createSubject
);
masterDataRouter.patch(
  '/subjects/:subjectId',
  authorizeRoles('ADMIN', 'TEACHER'),
  validateRequest(updateSubjectValidation),
  MasterDataController.updateSubject
);
masterDataRouter.post(
  '/chapters',
  authorizeRoles('ADMIN', 'TEACHER'),
  validateRequest(createChapterValidation),
  MasterDataController.createChapter
);
masterDataRouter.post(
  '/topics',
  authorizeRoles('ADMIN', 'TEACHER'),
  validateRequest(createTopicValidation),
  MasterDataController.createTopic
);
