import { z } from 'zod';
import { Request, Response, Router } from 'express';
import { prisma } from '../../config/prisma';
import { AuthenticatedActor } from '../../types/express';
import { ApiError } from '../../utils/ApiError';
import { apiResponse } from '../../utils/apiResponse';
import { catchAsync } from '../../utils/catchAsync';
import { authenticate, authorizeRoles } from '../../middlewares/auth.middleware';
import { validateRequest } from '../../middlewares/validate.middleware';
import { aiTutorAdapter } from '../../integrations/ai-tutor.adapter';

// Per-student sliding-window rate limiter (configurable via AI_DOUBT_RATE_LIMIT_PER_HOUR)
const studentRequestLog = new Map<string, number[]>();

export function checkAiDoubtRateLimit(studentId: string, now = Date.now()): void {
  const maxPerHour = Number(process.env.AI_DOUBT_RATE_LIMIT_PER_HOUR || '30');
  const windowMs = 60 * 60 * 1000;
  const timestamps = (studentRequestLog.get(studentId) || []).filter((t) => now - t < windowMs);
  if (timestamps.length >= maxPerHour) {
    throw new ApiError(
      429,
      'BUSINESS_RULE_VIOLATION',
      `Hourly AI tutor limit reached (${maxPerHour} questions/hour). Please try again shortly or ask your course teacher.`
    );
  }
  timestamps.push(now);
  studentRequestLog.set(studentId, timestamps);
}

const ALLOWED_AI_ATTACHMENT_MIMES = new Set([
  'image/png',
  'image/jpeg',
  'image/webp',
  'application/pdf',
]);

export const createConversationValidation = {
  body: z.object({
    courseId: z.string().uuid().optional().nullable(),
    subjectId: z.string().uuid().optional().nullable(),
    title: z.string().trim().min(2).max(200).optional(),
  }),
};

export const sendAiMessageValidation = {
  params: z.object({
    conversationId: z.string().uuid(),
  }),
  body: z.object({
    question: z.string().trim().min(2, 'Please type your question').max(4000),
    attachment: z
      .object({
        fileName: z.string().trim().min(1).max(255),
        mimeType: z.string().trim(),
        base64Data: z.string().min(10).max(12 * 1024 * 1024),
      })
      .optional()
      .nullable(),
  }),
};

export class AiDoubtsService {
  static async listConversations(actor: AuthenticatedActor) {
    const rows = await prisma.aiDoubtConversation.findMany({
      where: { studentId: actor.id },
      include: {
        course: { select: { id: true, code: true, title: true } },
        subject: { select: { id: true, name: true, code: true } },
        _count: { select: { messages: true } },
      },
      orderBy: { updatedAt: 'desc' },
      take: 50,
    });

    return rows.map((c) => ({
      id: c.id,
      title: c.title,
      provider: c.provider,
      totalTokens: c.totalTokens,
      courseId: c.courseId,
      courseTitle: c.course?.title || null,
      courseCode: c.course?.code || null,
      subjectId: c.subjectId,
      subjectName: c.subject?.name || null,
      messageCount: c._count.messages,
      createdAt: c.createdAt.toISOString(),
      updatedAt: c.updatedAt.toISOString(),
    }));
  }

  static async createConversation(
    actor: AuthenticatedActor,
    payload: { courseId?: string | null; subjectId?: string | null; title?: string }
  ) {
    if (payload.courseId && actor.role === 'STUDENT') {
      const enrolled = await prisma.enrollment.findFirst({
        where: {
          studentId: actor.id,
          courseId: payload.courseId,
          status: { in: ['ACTIVE', 'COMPLETED'] },
        },
        select: { id: true },
      });
      if (!enrolled) {
        throw ApiError.forbidden('You can only open AI doubts for courses you are actively enrolled in.');
      }
    }

    const created = await prisma.aiDoubtConversation.create({
      data: {
        studentId: actor.id,
        courseId: payload.courseId || null,
        subjectId: payload.subjectId || null,
        title: payload.title || 'New Academic Doubt',
        provider: aiTutorAdapter.getConfiguredProvider(),
      },
      include: {
        course: { select: { id: true, code: true, title: true } },
        subject: { select: { id: true, name: true, code: true } },
      },
    });

    return {
      id: created.id,
      title: created.title,
      provider: created.provider,
      totalTokens: created.totalTokens,
      courseId: created.courseId,
      courseTitle: created.course?.title || null,
      subjectId: created.subjectId,
      subjectName: created.subject?.name || null,
      messages: [],
      createdAt: created.createdAt.toISOString(),
      updatedAt: created.updatedAt.toISOString(),
    };
  }

  static async getConversationDetail(actor: AuthenticatedActor, conversationId: string) {
    const conv = await prisma.aiDoubtConversation.findUnique({
      where: { id: conversationId },
      include: {
        course: { select: { id: true, code: true, title: true } },
        subject: { select: { id: true, name: true, code: true } },
        messages: { orderBy: { createdAt: 'asc' } },
      },
    });

    if (!conv || conv.studentId !== actor.id) {
      throw ApiError.notFound('AI doubt conversation not found.');
    }

    return {
      id: conv.id,
      title: conv.title,
      provider: conv.provider,
      totalTokens: conv.totalTokens,
      courseId: conv.courseId,
      courseTitle: conv.course?.title || null,
      subjectId: conv.subjectId,
      subjectName: conv.subject?.name || null,
      messages: conv.messages.map((m) => ({
        id: m.id,
        role: m.role,
        content: m.content,
        attachmentName: m.attachmentName,
        attachmentMime: m.attachmentMime,
        tokensUsed: m.tokensUsed,
        createdAt: m.createdAt.toISOString(),
      })),
      createdAt: conv.createdAt.toISOString(),
      updatedAt: conv.updatedAt.toISOString(),
    };
  }

  static async sendMessage(
    actor: AuthenticatedActor,
    conversationId: string,
    payload: {
      question: string;
      attachment?: { fileName: string; mimeType: string; base64Data: string } | null;
    }
  ) {
    checkAiDoubtRateLimit(actor.id);

    if (payload.attachment && !ALLOWED_AI_ATTACHMENT_MIMES.has(payload.attachment.mimeType)) {
      throw ApiError.badRequest(
        'Unsupported attachment format. Upload a PNG, JPEG, WebP image or PDF document.'
      );
    }

    const conv = await prisma.aiDoubtConversation.findUnique({
      where: { id: conversationId },
      include: {
        course: { select: { title: true } },
        subject: { select: { name: true } },
        messages: { orderBy: { createdAt: 'asc' }, take: 20 },
      },
    });

    if (!conv || conv.studentId !== actor.id) {
      throw ApiError.notFound('AI doubt conversation not found.');
    }

    // Save user message first
    const userMessage = await prisma.aiDoubtMessage.create({
      data: {
        conversationId: conv.id,
        role: 'user',
        content: payload.question,
        attachmentName: payload.attachment?.fileName || null,
        attachmentMime: payload.attachment?.mimeType || null,
      },
    });

    // Call modular AI Tutor Adapter (Gemini / OpenAI)
    let aiResult;
    try {
      aiResult = await aiTutorAdapter.askTutor({
        courseTitle: conv.course?.title || null,
        subjectName: conv.subject?.name || null,
        history: conv.messages.map((m) => ({
          role: m.role === 'assistant' ? 'assistant' : 'user',
          content: m.content,
        })),
        question: payload.question,
        attachment: payload.attachment || null,
      });
    } catch (err) {
      const msg = err instanceof Error ? err.message : 'AI provider temporarily unavailable.';
      throw new ApiError(502, 'INTERNAL_SERVER_ERROR', msg);
    }

    const assistantMessage = await prisma.$transaction(async (tx) => {
      const savedReply = await tx.aiDoubtMessage.create({
        data: {
          conversationId: conv.id,
          role: 'assistant',
          content: aiResult.answer,
          tokensUsed: aiResult.tokensUsed,
        },
      });

      const autoTitle =
        conv.title === 'New Academic Doubt'
          ? payload.question.slice(0, 80)
          : conv.title;

      await tx.aiDoubtConversation.update({
        where: { id: conv.id },
        data: {
          title: autoTitle,
          provider: aiResult.provider,
          totalTokens: { increment: aiResult.tokensUsed },
        },
      });

      return savedReply;
    });

    return {
      userMessage: {
        id: userMessage.id,
        role: userMessage.role,
        content: userMessage.content,
        attachmentName: userMessage.attachmentName,
        createdAt: userMessage.createdAt.toISOString(),
      },
      assistantMessage: {
        id: assistantMessage.id,
        role: assistantMessage.role,
        content: assistantMessage.content,
        tokensUsed: assistantMessage.tokensUsed,
        createdAt: assistantMessage.createdAt.toISOString(),
      },
      provider: aiResult.provider,
      model: aiResult.model,
    };
  }

  static async regenerateLastResponse(actor: AuthenticatedActor, conversationId: string) {
    checkAiDoubtRateLimit(actor.id);

    const conv = await prisma.aiDoubtConversation.findUnique({
      where: { id: conversationId },
      include: {
        course: { select: { title: true } },
        subject: { select: { name: true } },
        messages: { orderBy: { createdAt: 'asc' } },
      },
    });

    if (!conv || conv.studentId !== actor.id) {
      throw ApiError.notFound('AI doubt conversation not found.');
    }

    const lastUserIdx = [...conv.messages].reverse().findIndex((m) => m.role === 'user');
    if (lastUserIdx === -1) {
      throw ApiError.badRequest('No student question found to regenerate.');
    }
    const targetIdx = conv.messages.length - 1 - lastUserIdx;
    const lastUserMsg = conv.messages[targetIdx];
    const priorHistory = conv.messages.slice(0, targetIdx);

    const aiResult = await aiTutorAdapter.askTutor({
      courseTitle: conv.course?.title || null,
      subjectName: conv.subject?.name || null,
      history: priorHistory.map((m) => ({
        role: m.role === 'assistant' ? 'assistant' : 'user',
        content: m.content,
      })),
      question: lastUserMsg.content,
    });

    const newReply = await prisma.$transaction(async (tx) => {
      // Remove previous assistant replies after last user message
      const trailingIds = conv.messages
        .slice(targetIdx + 1)
        .filter((m) => m.role === 'assistant')
        .map((m) => m.id);
      if (trailingIds.length > 0) {
        await tx.aiDoubtMessage.deleteMany({ where: { id: { in: trailingIds } } });
      }

      const saved = await tx.aiDoubtMessage.create({
        data: {
          conversationId: conv.id,
          role: 'assistant',
          content: aiResult.answer,
          tokensUsed: aiResult.tokensUsed,
        },
      });

      await tx.aiDoubtConversation.update({
        where: { id: conv.id },
        data: { totalTokens: { increment: aiResult.tokensUsed } },
      });

      return saved;
    });

    return {
      id: newReply.id,
      role: newReply.role,
      content: newReply.content,
      tokensUsed: newReply.tokensUsed,
      createdAt: newReply.createdAt.toISOString(),
    };
  }

  static async deleteConversation(actor: AuthenticatedActor, conversationId: string) {
    const conv = await prisma.aiDoubtConversation.findUnique({
      where: { id: conversationId },
      select: { id: true, studentId: true },
    });
    if (!conv || conv.studentId !== actor.id) {
      throw ApiError.notFound('AI doubt conversation not found.');
    }

    await prisma.aiDoubtConversation.delete({ where: { id: conversationId } });
    return { deleted: true, id: conversationId };
  }
}

export class AiDoubtsController {
  static status = catchAsync(async (_req: Request, res: Response) => {
    return apiResponse(res, 200, 'AI Tutor status retrieved', {
      configured: aiTutorAdapter.isConfigured(),
      provider: aiTutorAdapter.getConfiguredProvider(),
      maxOutputTokens: aiTutorAdapter.getMaxOutputTokens(),
    });
  });

  static list = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const items = await AiDoubtsService.listConversations(req.user);
    return apiResponse(res, 200, 'AI doubt conversations retrieved', items);
  });

  static create = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const conv = await AiDoubtsService.createConversation(req.user, req.body);
    return apiResponse(res, 201, 'AI doubt conversation created', conv);
  });

  static detail = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const conv = await AiDoubtsService.getConversationDetail(
      req.user,
      String(req.params.conversationId)
    );
    return apiResponse(res, 200, 'AI doubt conversation retrieved', conv);
  });

  static sendMessage = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const result = await AiDoubtsService.sendMessage(
      req.user,
      String(req.params.conversationId),
      req.body
    );
    return apiResponse(res, 201, 'AI tutor response generated', result);
  });

  static regenerate = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const reply = await AiDoubtsService.regenerateLastResponse(
      req.user,
      String(req.params.conversationId)
    );
    return apiResponse(res, 200, 'AI tutor response regenerated', reply);
  });

  static remove = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const result = await AiDoubtsService.deleteConversation(
      req.user,
      String(req.params.conversationId)
    );
    return apiResponse(res, 200, 'AI doubt conversation deleted', result);
  });
}

export const aiDoubtsRouter = Router();
aiDoubtsRouter.use(authenticate);
aiDoubtsRouter.use(authorizeRoles('STUDENT', 'ADMIN'));

aiDoubtsRouter.get('/status', AiDoubtsController.status);
aiDoubtsRouter.get('/conversations', AiDoubtsController.list);
aiDoubtsRouter.post(
  '/conversations',
  validateRequest(createConversationValidation),
  AiDoubtsController.create
);
aiDoubtsRouter.get('/conversations/:conversationId', AiDoubtsController.detail);
aiDoubtsRouter.post(
  '/conversations/:conversationId/messages',
  validateRequest(sendAiMessageValidation),
  AiDoubtsController.sendMessage
);
aiDoubtsRouter.post(
  '/conversations/:conversationId/regenerate',
  AiDoubtsController.regenerate
);
aiDoubtsRouter.delete('/conversations/:conversationId', AiDoubtsController.remove);
