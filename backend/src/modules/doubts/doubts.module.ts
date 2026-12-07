import { z } from 'zod';
import { Request, Response, Router } from 'express';
import { AcademicDoubtStatus, NotificationPriority, Prisma } from '@prisma/client';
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

export const createDoubtValidation = {
  body: z.object({
    courseId: z.string().uuid(),
    subjectId: z.string().uuid().optional().nullable(),
    batchLabel: z.string().trim().max(80).optional().nullable(),
    title: z.string().trim().min(3).max(200),
    questionText: z.string().trim().min(5).max(4000),
    priority: z.enum(['LOW', 'NORMAL', 'HIGH', 'URGENT']).default('NORMAL'),
    attachmentName: z.string().trim().max(255).optional().nullable(),
  }),
};

export const replyDoubtValidation = {
  params: z.object({ doubtId: z.string().uuid() }),
  body: z.object({
    message: z.string().trim().min(2).max(4000),
    attachmentName: z.string().trim().max(255).optional().nullable(),
  }),
};

export const updateDoubtStatusValidation = {
  params: z.object({ doubtId: z.string().uuid() }),
  body: z.object({
    status: z.enum(['PENDING', 'ASSIGNED', 'IN_PROGRESS', 'ANSWERED', 'RESOLVED']).optional(),
    assignedTeacherId: z.string().uuid().optional().nullable(),
    priority: z.enum(['LOW', 'NORMAL', 'HIGH', 'URGENT']).optional(),
  }),
};

export class AcademicDoubtsService {
  static async listDoubts(actor: AuthenticatedActor, rawQuery: Record<string, unknown>) {
    const where: Prisma.AcademicDoubtWhereInput = {};

    if (actor.role === 'STUDENT') {
      where.studentId = actor.id;
    } else if (actor.role === 'TEACHER') {
      where.course = {
        teacherAssignments: {
          some: { teacherId: actor.id, status: 'ACTIVE' },
        },
      };
    }

    if (typeof rawQuery.courseId === 'string' && rawQuery.courseId) {
      where.courseId = rawQuery.courseId;
    }
    if (typeof rawQuery.subjectId === 'string' && rawQuery.subjectId) {
      where.subjectId = rawQuery.subjectId;
    }
    if (typeof rawQuery.batchLabel === 'string' && rawQuery.batchLabel) {
      where.batchLabel = rawQuery.batchLabel;
    }
    if (typeof rawQuery.status === 'string' && rawQuery.status) {
      where.status = rawQuery.status as AcademicDoubtStatus;
    }

    const rows = await prisma.academicDoubt.findMany({
      where,
      include: {
        course: { select: { id: true, code: true, title: true } },
        subject: { select: { id: true, name: true, code: true } },
        student: { select: { id: true, fullName: true, email: true } },
        assignedTeacher: { select: { id: true, fullName: true, email: true } },
        messages: {
          include: {
            sender: { select: { id: true, fullName: true, role: true } },
          },
          orderBy: { createdAt: 'asc' },
        },
      },
      orderBy: { updatedAt: 'desc' },
      take: 100,
    });

    return rows.map((d) => ({
      id: d.id,
      courseId: d.courseId,
      courseCode: d.course.code,
      courseTitle: d.course.title,
      subjectId: d.subjectId,
      subjectName: d.subject?.name || null,
      batchLabel: d.batchLabel,
      studentId: d.studentId,
      studentName: d.student.fullName,
      studentEmail: d.student.email,
      assignedTeacherId: d.assignedTeacherId,
      assignedTeacherName: d.assignedTeacher?.fullName || null,
      title: d.title,
      questionText: d.questionText,
      attachmentName: d.attachmentName,
      priority: d.priority,
      status: d.status,
      answeredAt: d.answeredAt ? d.answeredAt.toISOString() : null,
      resolvedAt: d.resolvedAt ? d.resolvedAt.toISOString() : null,
      createdAt: d.createdAt.toISOString(),
      updatedAt: d.updatedAt.toISOString(),
      messages: d.messages.map((m) => ({
        id: m.id,
        senderId: m.senderId,
        senderName: m.sender.fullName,
        senderRole: m.sender.role,
        message: m.message,
        attachmentName: m.attachmentName,
        createdAt: m.createdAt.toISOString(),
      })),
    }));
  }

  static async getTeacherDoubtStats(actor: AuthenticatedActor) {
    const where: Prisma.AcademicDoubtWhereInput =
      actor.role === 'TEACHER'
        ? {
            course: {
              teacherAssignments: { some: { teacherId: actor.id, status: 'ACTIVE' } },
            },
          }
        : {};

    const grouped = await prisma.academicDoubt.groupBy({
      by: ['status'],
      where,
      _count: { _all: true },
    });

    const counts: Record<string, number> = {
      PENDING: 0,
      ASSIGNED: 0,
      IN_PROGRESS: 0,
      ANSWERED: 0,
      RESOLVED: 0,
    };
    for (const g of grouped) {
      counts[g.status] = g._count._all;
    }

    return {
      total: Object.values(counts).reduce((a, b) => a + b, 0),
      unanswered: counts.PENDING + counts.ASSIGNED + counts.IN_PROGRESS,
      ...counts,
    };
  }

  static async createDoubt(
    actor: AuthenticatedActor,
    payload: {
      courseId: string;
      subjectId?: string | null;
      batchLabel?: string | null;
      title: string;
      questionText: string;
      priority: NotificationPriority;
      attachmentName?: string | null;
    }
  ) {
    await assertCourseAccessScope(actor, payload.courseId);

    const primaryTeacher = await prisma.courseTeacherAssignment.findFirst({
      where: { courseId: payload.courseId, status: 'ACTIVE' },
      orderBy: { assignmentRole: 'asc' },
      select: { teacherId: true },
    });

    return prisma.$transaction(async (tx) => {
      const doubt = await tx.academicDoubt.create({
        data: {
          courseId: payload.courseId,
          subjectId: payload.subjectId || null,
          batchLabel: payload.batchLabel || null,
          studentId: actor.id,
          assignedTeacherId: primaryTeacher?.teacherId || null,
          title: payload.title,
          questionText: payload.questionText,
          priority: payload.priority,
          attachmentName: payload.attachmentName || null,
          status: primaryTeacher ? 'ASSIGNED' : 'PENDING',
        },
      });

      if (primaryTeacher) {
        await tx.notification.create({
          data: {
            recipientUserId: primaryTeacher.teacherId,
            type: 'STUDENT_DOUBT',
            category: 'ACADEMIC',
            priority: payload.priority,
            title: `New Student Doubt: ${payload.title}`,
            body: `${actor.fullName} asked: ${payload.questionText.slice(0, 160)}`,
            actionUrl: '/teacher/doubts',
          },
        });
      }

      return doubt;
    });
  }

  static async replyToDoubt(
    actor: AuthenticatedActor,
    doubtId: string,
    payload: { message: string; attachmentName?: string | null }
  ) {
    const doubt = await prisma.academicDoubt.findUnique({ where: { id: doubtId } });
    if (!doubt) throw ApiError.notFound('Academic doubt not found.');

    if (actor.role === 'STUDENT' && doubt.studentId !== actor.id) {
      throw ApiError.forbidden('Students may only reply to their own doubts.');
    }
    if (actor.role === 'TEACHER') {
      await assertCourseAccessScope(actor, doubt.courseId);
    }

    return prisma.$transaction(async (tx) => {
      const msg = await tx.academicDoubtMessage.create({
        data: {
          doubtId,
          senderId: actor.id,
          message: payload.message,
          attachmentName: payload.attachmentName || null,
        },
      });

      const isTeacherOrAdmin = actor.role === 'TEACHER' || actor.role === 'ADMIN';
      await tx.academicDoubt.update({
        where: { id: doubtId },
        data: {
          status: isTeacherOrAdmin ? 'ANSWERED' : 'IN_PROGRESS',
          assignedTeacherId:
            actor.role === 'TEACHER' && !doubt.assignedTeacherId
              ? actor.id
              : doubt.assignedTeacherId,
          answeredAt: isTeacherOrAdmin ? new Date() : doubt.answeredAt,
        },
      });

      if (isTeacherOrAdmin) {
        await tx.notification.create({
          data: {
            recipientUserId: doubt.studentId,
            type: 'DOUBT_ANSWERED',
            category: 'ACADEMIC',
            priority: 'NORMAL',
            title: `Teacher Replied: ${doubt.title}`,
            body: `${actor.fullName} answered your doubt.`,
            actionUrl: '/student/courses',
          },
        });
      }

      return msg;
    });
  }

  static async updateDoubtStatus(
    actor: AuthenticatedActor,
    doubtId: string,
    payload: {
      status?: AcademicDoubtStatus;
      assignedTeacherId?: string | null;
      priority?: NotificationPriority;
    }
  ) {
    const doubt = await prisma.academicDoubt.findUnique({ where: { id: doubtId } });
    if (!doubt) throw ApiError.notFound('Academic doubt not found.');

    if (actor.role === 'STUDENT') {
      if (doubt.studentId !== actor.id) {
        throw ApiError.forbidden('You can only update your own doubts.');
      }
      if (payload.status && payload.status !== 'RESOLVED' && payload.status !== 'PENDING') {
        throw ApiError.forbidden('Students can only mark their own doubt Resolved or reopen it.');
      }
    } else if (actor.role === 'TEACHER') {
      await assertCourseAccessScope(actor, doubt.courseId);
    }

    return prisma.academicDoubt.update({
      where: { id: doubtId },
      data: {
        status: payload.status,
        priority: payload.priority,
        assignedTeacherId: payload.assignedTeacherId,
        resolvedAt: payload.status === 'RESOLVED' ? new Date() : payload.status === 'PENDING' ? null : undefined,
      },
    });
  }
}

export class AcademicDoubtsController {
  static list = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const items = await AcademicDoubtsService.listDoubts(
      req.user,
      req.query as Record<string, unknown>
    );
    return apiResponse(res, 200, 'Academic doubts retrieved', items);
  });

  static stats = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const stats = await AcademicDoubtsService.getTeacherDoubtStats(req.user);
    return apiResponse(res, 200, 'Doubt statistics retrieved', stats);
  });

  static create = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const created = await AcademicDoubtsService.createDoubt(req.user, req.body);
    return apiResponse(res, 201, 'Academic doubt submitted', created);
  });

  static reply = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const msg = await AcademicDoubtsService.replyToDoubt(
      req.user,
      String(req.params.doubtId),
      req.body
    );
    return apiResponse(res, 201, 'Reply added to doubt thread', msg);
  });

  static updateStatus = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const updated = await AcademicDoubtsService.updateDoubtStatus(
      req.user,
      String(req.params.doubtId),
      req.body
    );
    return apiResponse(res, 200, 'Doubt status updated', updated);
  });
}

export const doubtsRouter = Router();
doubtsRouter.use(authenticate);

doubtsRouter.get('/', AcademicDoubtsController.list);
doubtsRouter.get(
  '/stats',
  authorizeRoles('TEACHER', 'ADMIN'),
  AcademicDoubtsController.stats
);
doubtsRouter.post(
  '/',
  authorizeRoles('STUDENT', 'ADMIN'),
  validateRequest(createDoubtValidation),
  AcademicDoubtsController.create
);
doubtsRouter.post(
  '/:doubtId/messages',
  validateRequest(replyDoubtValidation),
  AcademicDoubtsController.reply
);
doubtsRouter.patch(
  '/:doubtId',
  validateRequest(updateDoubtStatusValidation),
  AcademicDoubtsController.updateStatus
);
