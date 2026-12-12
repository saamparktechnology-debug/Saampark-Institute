import crypto from 'crypto';
import fs from 'fs';
import path from 'path';
import { z } from 'zod';
import { Request, Response, Router } from 'express';
import { CourseStatus, Prisma } from '@prisma/client';
import { prisma } from '../../config/prisma';
import { env } from '../../config/env';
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
import { OmnichannelMessagingService } from '../../integrations/messaging.adapter';
import { buildSafeYouTubeEmbedUrl } from '../../integrations/providers.adapter';

// ----------------------------------------------------------------------------
// LOCAL VPS RECORDING STORAGE CONFIG (/backend/uploads/recordings)
// ----------------------------------------------------------------------------

export const MAX_RECORDING_SIZE_BYTES = 500 * 1024 * 1024; // 500 MB max per recording

export const RECORDING_MIME_TO_EXT: Record<string, string> = {
  'video/webm': '.webm',
  'video/mp4': '.mp4',
  'video/x-matroska': '.mkv',
  'video/quicktime': '.mov',
  'video/ogg': '.ogg',
};

export const RECORDING_EXT_TO_MIME: Record<string, string> = {
  '.webm': 'video/webm',
  '.mp4': 'video/mp4',
  '.mkv': 'video/x-matroska',
  '.mov': 'video/quicktime',
  '.ogg': 'video/ogg',
};

export function getRecordingsUploadDir(): string {
  const configured = env.LOCAL_UPLOAD_DIR || './uploads';
  const baseDir = path.resolve(
    process.cwd(),
    configured && !configured.startsWith('/var/www') ? configured : './uploads'
  );
  return path.join(baseDir, 'recordings');
}

export function resolveLocalRecordingPath(fileKey: string): string {
  const safeName = path.basename(fileKey).replace(/[^a-zA-Z0-9._-]/g, '');
  if (!safeName || safeName.includes('..')) {
    throw ApiError.badRequest('Invalid recording file identifier.', 'VALIDATION_ERROR');
  }
  return path.join(getRecordingsUploadDir(), safeName);
}

export function getMimeTypeForRecordingFile(fileKey: string): string {
  const ext = path.extname(fileKey).toLowerCase();
  return RECORDING_EXT_TO_MIME[ext] || 'video/webm';
}

export function getLocalRecordingFileSize(fileKey: string): number | null {
  try {
    const fullPath = resolveLocalRecordingPath(fileKey);
    if (fs.existsSync(fullPath)) {
      return fs.statSync(fullPath).size;
    }
    return null;
  } catch {
    return null;
  }
}

// ----------------------------------------------------------------------------
// YOUTUBE VIDEO ID EXTRACTION, ANTI-PIRACY WATERMARK & WATCH PROGRESS (C-022)
// ----------------------------------------------------------------------------

const YOUTUBE_ID_PATTERN = /^[a-zA-Z0-9_-]{11}$/;

/**
 * Extracts a clean 11-character YouTube video ID from either a direct ID or a standard YouTube URL.
 * Rejects raw HTML/iframe injection attempts (C-022).
 */
export function extractAndValidateYouTubeVideoId(rawInput: string): string {
  const trimmed = rawInput.trim();

  if (trimmed.includes('<') || trimmed.includes('>') || trimmed.toLowerCase().includes('iframe')) {
    throw ApiError.badRequest(
      'Raw HTML or iframe tags are prohibited. Provide a YouTube Video ID or URL.',
      'VALIDATION_ERROR'
    );
  }

  if (YOUTUBE_ID_PATTERN.test(trimmed)) {
    return trimmed;
  }

  try {
    const parsed = new URL(trimmed);
    const host = parsed.hostname.replace(/^www\./, '').toLowerCase();

    if (host === 'youtu.be') {
      const candidate = parsed.pathname.slice(1).split('/')[0];
      if (YOUTUBE_ID_PATTERN.test(candidate)) return candidate;
    }

    if (host === 'youtube.com' || host === 'youtube-nocookie.com' || host === 'm.youtube.com') {
      const vParam = parsed.searchParams.get('v');
      if (vParam && YOUTUBE_ID_PATTERN.test(vParam)) return vParam;

      const pathSegments = parsed.pathname.split('/').filter(Boolean);
      if (
        (pathSegments[0] === 'embed' ||
          pathSegments[0] === 'shorts' ||
          pathSegments[0] === 'live') &&
        pathSegments[1] &&
        YOUTUBE_ID_PATTERN.test(pathSegments[1])
      ) {
        return pathSegments[1];
      }
    }
  } catch {
    // Fall through to validation error below
  }

  throw ApiError.badRequest(
    'Invalid YouTube Video ID or URL. Must resolve to a valid 11-character YouTube video identifier.',
    'VALIDATION_ERROR'
  );
}

/**
 * Builds deterministic anti-piracy dynamic watermark payload tied to the authenticated viewer.
 */
export function buildStudentWatermarkPayload(actor: {
  id: string;
  fullName: string;
  email: string;
  phone?: string | null;
}) {
  const phoneOrShortId = actor.phone || `ID:${actor.id.slice(0, 8).toUpperCase()}`;
  return {
    studentFullName: actor.fullName,
    studentEmail: actor.email,
    studentPhone: phoneOrShortId,
    watermarkText: `${actor.fullName} • ${actor.email} • ${phoneOrShortId}`,
  };
}

// ----------------------------------------------------------------------------
// VALIDATION SCHEMAS & TYPES
// ----------------------------------------------------------------------------

export const createRecordingValidation = {
  body: z.object({
    courseId: z.string().uuid('Valid courseId UUID is required'),
    liveClassId: z.string().uuid().optional().nullable(),
    title: z.string().trim().min(3, 'Recording title is required').max(200),
    youtubeUrlOrId: z
      .string()
      .trim()
      .min(11, 'Provide a valid 11-character YouTube video ID or watch URL')
      .max(255),
    durationSeconds: z.number().int().min(0).default(0),
    status: z.enum(['DRAFT', 'PUBLISHED', 'ARCHIVED']).default('PUBLISHED'),
  }),
};

export const updateRecordingValidation = {
  params: z.object({
    recordingId: z.string().uuid('Valid recordingId UUID is required'),
  }),
  body: z.object({
    title: z.string().trim().min(3, 'Title must be at least 3 characters').max(200).optional(),
    liveClassId: z.string().uuid().optional().nullable(),
    durationSeconds: z.number().int().min(0).optional(),
    status: z.enum(['DRAFT', 'PUBLISHED', 'ARCHIVED']).optional(),
    youtubeUrlOrId: z.string().trim().min(11).max(255).optional(),
  }),
};

export const updateRecordingStatusValidation = {
  params: z.object({
    recordingId: z.string().uuid('Valid recordingId UUID is required'),
  }),
  body: z.object({
    status: z.enum(['DRAFT', 'PUBLISHED', 'ARCHIVED']),
  }),
};

export const recordingIdParamValidation = {
  params: z.object({
    recordingId: z.string().uuid('Valid recordingId UUID is required'),
  }),
};

export const saveWatchProgressValidation = {
  params: z.object({
    recordingId: z.string().uuid('Valid recordingId UUID is required'),
  }),
  body: z.object({
    lastPositionSeconds: z.number().int().min(0),
    watchedSeconds: z.number().int().min(0),
    completed: z.boolean().optional(),
  }),
};

export interface RecordingWatchProgressDto {
  lastPositionSeconds: number;
  watchedSeconds: number;
  completionPercent: number;
  completed: boolean;
  updatedAt: string;
}

export interface ClassRecordingDto {
  id: string;
  courseId: string;
  courseCode: string;
  courseTitle: string;
  liveClassId: string | null;
  liveClassTitle: string | null;
  title: string;
  provider: string;
  youtubeVideoId: string;
  safeEmbedUrl: string;
  streamUrl: string | null;
  downloadUrl: string | null;
  fileSizeBytes: number | null;
  canDownload: boolean;
  durationSeconds: number;
  status: CourseStatus;
  publishedAt: string;
  createdAt: string;
  watermarkMeta: {
    studentFullName: string;
    studentEmail: string;
    studentPhone: string;
    watermarkText: string;
  };
  myWatchProgress: RecordingWatchProgressDto | null;
  watchAnalytics?: {
    uniqueViewersCount: number;
    completedViewersCount: number;
    averageCompletionPercent: number;
  };
}

// ----------------------------------------------------------------------------
// SERVICE
// ----------------------------------------------------------------------------

export class RecordingsService {
  private static buildRecordingDto(
    r: {
      id: string;
      courseId: string;
      liveClassId: string | null;
      title: string;
      provider: string;
      youtubeVideoId: string;
      durationSeconds: number;
      status: CourseStatus;
      publishedAt: Date;
      createdAt: Date;
      course: { id: string; code: string; title: string };
      liveClass?: { id: string; title: string } | null;
    },
    actor: AuthenticatedActor,
    watermarkMeta: ClassRecordingDto['watermarkMeta'],
    myWatchProgress: RecordingWatchProgressDto | null,
    watchAnalytics?: ClassRecordingDto['watchAnalytics']
  ): ClassRecordingDto {
    const isLocal = r.provider === 'LOCAL_VPS';
    const canDownload = isLocal && (actor.role === 'ADMIN' || actor.role === 'TEACHER');

    const startParam =
      !isLocal &&
      myWatchProgress &&
      myWatchProgress.lastPositionSeconds > 5 &&
      !myWatchProgress.completed
        ? `&start=${Math.floor(myWatchProgress.lastPositionSeconds)}`
        : '';

    return {
      id: r.id,
      courseId: r.courseId,
      courseCode: r.course.code,
      courseTitle: r.course.title,
      liveClassId: r.liveClassId,
      liveClassTitle: r.liveClass?.title || null,
      title: r.title,
      provider: r.provider,
      youtubeVideoId: r.youtubeVideoId,
      safeEmbedUrl: isLocal
        ? `/api/v1/recordings/${r.id}/stream`
        : `${buildSafeYouTubeEmbedUrl(r.youtubeVideoId)}${startParam}`,
      streamUrl: isLocal ? `/api/v1/recordings/${r.id}/stream` : null,
      downloadUrl: canDownload ? `/api/v1/recordings/${r.id}/download` : null,
      fileSizeBytes: isLocal ? getLocalRecordingFileSize(r.youtubeVideoId) : null,
      canDownload,
      durationSeconds: r.durationSeconds,
      status: r.status,
      publishedAt: r.publishedAt.toISOString(),
      createdAt: r.createdAt.toISOString(),
      watermarkMeta,
      myWatchProgress,
      watchAnalytics,
    };
  }

  /**
   * Lists recorded classes strictly scoped by role (C-013, C-022, C-026, C-027)
   * and attaches anti-piracy viewer watermark metadata + resume watch progress.
   */
  static async listRecordings(
    actor: AuthenticatedActor,
    rawQuery: Record<string, unknown>
  ): Promise<ClassRecordingDto[]> {
    const where: Prisma.ClassRecordingWhereInput = {};

    if (typeof rawQuery.courseId === 'string' && rawQuery.courseId.trim()) {
      const requestedCourseId = rawQuery.courseId.trim();
      await assertCourseAccessScope(actor, requestedCourseId);
      where.courseId = requestedCourseId;
    }

    if (actor.role === 'TEACHER') {
      where.course = {
        teacherAssignments: {
          some: {
            teacherId: actor.id,
            status: 'ACTIVE',
          },
        },
      };
    } else if (actor.role === 'STUDENT') {
      where.status = 'PUBLISHED';
      where.course = {
        enrollments: {
          some: {
            studentId: actor.id,
            status: { in: ['ACTIVE', 'COMPLETED'] },
          },
        },
      };
    } else if (actor.role === 'ADMIN' && typeof rawQuery.status === 'string') {
      where.status = rawQuery.status as CourseStatus;
    }

    const [rows, actorUser] = await Promise.all([
      prisma.classRecording.findMany({
        where,
        include: {
          course: { select: { id: true, code: true, title: true } },
          liveClass: { select: { id: true, title: true } },
        },
        orderBy: { publishedAt: 'desc' },
      }),
      prisma.user.findUnique({
        where: { id: actor.id },
        select: { id: true, fullName: true, email: true, phone: true },
      }),
    ]);

    const recordingIds = rows.map((r) => r.id);
    const watchLogs =
      recordingIds.length > 0
        ? await prisma.auditLog.findMany({
            where: {
              entityType: 'ClassRecording',
              entityId: { in: recordingIds },
              action: 'RECORDING_WATCH_PROGRESS_SYNC',
            },
            orderBy: { createdAt: 'desc' },
          })
        : [];

    // Latest watch progress per (recordingId, userId)
    const latestByRecAndUser = new Map<string, RecordingWatchProgressDto>();
    for (const log of watchLogs) {
      if (!log.entityId || !log.actorUserId || !log.afterDataJson) continue;
      const key = `${log.entityId}:${log.actorUserId}`;
      if (latestByRecAndUser.has(key)) continue;
      try {
        const parsed = JSON.parse(log.afterDataJson) as Partial<RecordingWatchProgressDto>;
        latestByRecAndUser.set(key, {
          lastPositionSeconds: Number(parsed.lastPositionSeconds || 0),
          watchedSeconds: Number(parsed.watchedSeconds || 0),
          completionPercent: Number(parsed.completionPercent || 0),
          completed: Boolean(parsed.completed),
          updatedAt: parsed.updatedAt || log.createdAt.toISOString(),
        });
      } catch {
        // Ignore malformed JSON
      }
    }

    const watermarkMeta = buildStudentWatermarkPayload({
      id: actor.id,
      fullName: actorUser?.fullName || actor.fullName,
      email: actorUser?.email || actor.email,
      phone: actorUser?.phone || null,
    });

    return rows.map((r) => {
      const myWatchProgress = latestByRecAndUser.get(`${r.id}:${actor.id}`) || null;

      let watchAnalytics: ClassRecordingDto['watchAnalytics'];
      if (actor.role !== 'STUDENT') {
        const entriesForRec: RecordingWatchProgressDto[] = [];
        for (const [key, val] of latestByRecAndUser.entries()) {
          if (key.startsWith(`${r.id}:`)) {
            entriesForRec.push(val);
          }
        }
        const uniqueViewersCount = entriesForRec.length;
        const completedViewersCount = entriesForRec.filter((e) => e.completed).length;
        const averageCompletionPercent =
          uniqueViewersCount > 0
            ? Number(
                (
                  entriesForRec.reduce((acc, e) => acc + e.completionPercent, 0) /
                  uniqueViewersCount
                ).toFixed(1)
              )
            : 0;
        watchAnalytics = {
          uniqueViewersCount,
          completedViewersCount,
          averageCompletionPercent,
        };
      }

      return this.buildRecordingDto(r, actor, watermarkMeta, myWatchProgress, watchAnalytics);
    });
  }

  /**
   * Saves student watch-time progress and resume position (`POST /api/v1/recordings/:recordingId/progress`).
   */
  static async saveWatchProgress(
    actor: AuthenticatedActor,
    recordingId: string,
    payload: {
      lastPositionSeconds: number;
      watchedSeconds: number;
      completed?: boolean;
    }
  ): Promise<RecordingWatchProgressDto> {
    const rec = await prisma.classRecording.findUnique({
      where: { id: recordingId },
    });
    if (!rec) {
      throw ApiError.notFound('Class recording not found.');
    }

    await assertCourseAccessScope(actor, rec.courseId);

    const duration = Math.max(1, rec.durationSeconds || 1800);
    const effectiveWatched = Math.max(payload.watchedSeconds, payload.lastPositionSeconds);
    const rawPct = Math.min(100, Math.round((effectiveWatched / duration) * 100));
    const completed = Boolean(payload.completed) || rawPct >= 90;
    const completionPercent = completed ? 100 : rawPct;
    const updatedAt = new Date().toISOString();

    const progressDto: RecordingWatchProgressDto = {
      lastPositionSeconds: payload.lastPositionSeconds,
      watchedSeconds: effectiveWatched,
      completionPercent,
      completed,
      updatedAt,
    };

    await prisma.auditLog.create({
      data: {
        actorUserId: actor.id,
        action: 'RECORDING_WATCH_PROGRESS_SYNC',
        entityType: 'ClassRecording',
        entityId: recordingId,
        afterDataJson: JSON.stringify(progressDto),
      },
    });

    return progressDto;
  }

  /**
   * Registers a new YouTube recorded class using a validated 11-character video ID (C-022).
   */
  static async createRecording(
    actor: AuthenticatedActor,
    payload: {
      courseId: string;
      liveClassId?: string | null;
      title: string;
      youtubeUrlOrId: string;
      durationSeconds: number;
      status: CourseStatus;
    }
  ): Promise<ClassRecordingDto> {
    if (actor.role !== 'ADMIN' && actor.role !== 'TEACHER') {
      throw ApiError.forbidden('Only Administrators or assigned Teachers can publish class recordings.');
    }

    await assertCourseAccessScope(actor, payload.courseId);

    const youtubeVideoId = extractAndValidateYouTubeVideoId(payload.youtubeUrlOrId);

    const created = await prisma.$transaction(async (tx) => {
      const rec = await tx.classRecording.create({
        data: {
          courseId: payload.courseId,
          liveClassId: payload.liveClassId || null,
          title: payload.title,
          provider: 'YOUTUBE',
          youtubeVideoId,
          durationSeconds: payload.durationSeconds,
          status: payload.status,
          publishedAt: new Date(),
        },
        include: {
          course: { select: { id: true, code: true, title: true } },
          liveClass: { select: { id: true, title: true } },
        },
      });

      await tx.auditLog.create({
        data: {
          actorUserId: actor.id,
          action: 'CLASS_RECORDING_PUBLISHED',
          entityType: 'ClassRecording',
          entityId: rec.id,
          afterDataJson: JSON.stringify({
            courseId: rec.courseId,
            title: rec.title,
            provider: rec.provider,
            youtubeVideoId: rec.youtubeVideoId,
            status: rec.status,
          }),
        },
      });

      return rec;
    });

    await OmnichannelMessagingService.dispatchToCourseCohort({
      actorId: actor.id,
      courseId: created.courseId,
      eventType: 'RECORDING_PUBLISHED',
      title: `Recorded Class Uploaded: ${created.title}`,
      body: `The recorded class video for ${created.course.code} (${created.title}) is now available in your Recorded Classes library.`,
    });

    return this.buildRecordingDto(
      created,
      actor,
      buildStudentWatermarkPayload({
        id: actor.id,
        fullName: actor.fullName,
        email: actor.email,
      }),
      null,
      {
        uniqueViewersCount: 0,
        completedViewersCount: 0,
        averageCompletionPercent: 0,
      }
    );
  }

  /**
   * Registers a locally uploaded video file saved under `/backend/uploads/recordings/<fileKey>`.
   */
  static async createLocalUploadedRecording(
    actor: AuthenticatedActor,
    payload: {
      courseId: string;
      liveClassId?: string | null;
      title: string;
      fileKey: string;
      durationSeconds: number;
      status: CourseStatus;
    }
  ): Promise<ClassRecordingDto> {
    if (actor.role !== 'ADMIN' && actor.role !== 'TEACHER') {
      throw ApiError.forbidden('Only Administrators or assigned Teachers can upload class recordings.');
    }

    await assertCourseAccessScope(actor, payload.courseId);

    const created = await prisma.$transaction(async (tx) => {
      const rec = await tx.classRecording.create({
        data: {
          courseId: payload.courseId,
          liveClassId: payload.liveClassId || null,
          title: payload.title,
          provider: 'LOCAL_VPS',
          youtubeVideoId: payload.fileKey,
          durationSeconds: payload.durationSeconds,
          status: payload.status,
          publishedAt: new Date(),
        },
        include: {
          course: { select: { id: true, code: true, title: true } },
          liveClass: { select: { id: true, title: true } },
        },
      });

      await tx.auditLog.create({
        data: {
          actorUserId: actor.id,
          action: 'CLASS_RECORDING_UPLOADED_LOCAL',
          entityType: 'ClassRecording',
          entityId: rec.id,
          afterDataJson: JSON.stringify({
            courseId: rec.courseId,
            title: rec.title,
            provider: 'LOCAL_VPS',
            fileKey: payload.fileKey,
            status: rec.status,
          }),
        },
      });

      return rec;
    });

    if (created.status === 'PUBLISHED') {
      await OmnichannelMessagingService.dispatchToCourseCohort({
        actorId: actor.id,
        courseId: created.courseId,
        eventType: 'RECORDING_PUBLISHED',
        title: `Recorded Class Uploaded: ${created.title}`,
        body: `A new recorded class for ${created.course.code} (${created.title}) is now available in your Recorded Classes library.`,
      });
    }

    return this.buildRecordingDto(
      created,
      actor,
      buildStudentWatermarkPayload({
        id: actor.id,
        fullName: actor.fullName,
        email: actor.email,
      }),
      null,
      {
        uniqueViewersCount: 0,
        completedViewersCount: 0,
        averageCompletionPercent: 0,
      }
    );
  }

  /**
   * Updates recording metadata (title, duration, status, liveClassId, or YouTube ID).
   * Scoped to ADMIN (all courses) and TEACHER (actively assigned courses only).
   */
  static async updateRecording(
    actor: AuthenticatedActor,
    recordingId: string,
    payload: {
      title?: string;
      liveClassId?: string | null;
      durationSeconds?: number;
      status?: CourseStatus;
      youtubeUrlOrId?: string;
    }
  ): Promise<ClassRecordingDto> {
    if (actor.role !== 'ADMIN' && actor.role !== 'TEACHER') {
      throw ApiError.forbidden('Only Administrators or assigned Teachers can edit class recordings.');
    }

    const existing = await prisma.classRecording.findUnique({
      where: { id: recordingId },
    });
    if (!existing) {
      throw ApiError.notFound('Class recording not found.');
    }

    await assertCourseAccessScope(actor, existing.courseId);

    const updateData: Prisma.ClassRecordingUpdateInput = {};
    if (payload.title !== undefined) updateData.title = payload.title;
    if (payload.durationSeconds !== undefined) updateData.durationSeconds = payload.durationSeconds;
    if (payload.status !== undefined) updateData.status = payload.status;
    if (payload.liveClassId !== undefined) {
      updateData.liveClass = payload.liveClassId
        ? { connect: { id: payload.liveClassId } }
        : { disconnect: true };
    }
    if (payload.youtubeUrlOrId !== undefined && existing.provider === 'YOUTUBE') {
      updateData.youtubeVideoId = extractAndValidateYouTubeVideoId(payload.youtubeUrlOrId);
    }

    const updated = await prisma.$transaction(async (tx) => {
      const rec = await tx.classRecording.update({
        where: { id: recordingId },
        data: updateData,
        include: {
          course: { select: { id: true, code: true, title: true } },
          liveClass: { select: { id: true, title: true } },
        },
      });

      await tx.auditLog.create({
        data: {
          actorUserId: actor.id,
          action: 'CLASS_RECORDING_UPDATED',
          entityType: 'ClassRecording',
          entityId: recordingId,
          beforeDataJson: JSON.stringify({
            title: existing.title,
            durationSeconds: existing.durationSeconds,
            status: existing.status,
          }),
          afterDataJson: JSON.stringify({
            title: rec.title,
            durationSeconds: rec.durationSeconds,
            status: rec.status,
          }),
        },
      });

      return rec;
    });

    return this.buildRecordingDto(
      updated,
      actor,
      buildStudentWatermarkPayload({
        id: actor.id,
        fullName: actor.fullName,
        email: actor.email,
      }),
      null
    );
  }

  static async updateRecordingStatus(
    actor: AuthenticatedActor,
    recordingId: string,
    status: CourseStatus
  ): Promise<ClassRecordingDto> {
    return this.updateRecording(actor, recordingId, { status });
  }

  /**
   * Deletes a recording record and removes its physical file from `/backend/uploads/recordings/` if LOCAL_VPS.
   * Scoped to ADMIN (all courses) and TEACHER (actively assigned courses only).
   */
  static async deleteRecording(
    actor: AuthenticatedActor,
    recordingId: string
  ): Promise<{ id: string; deletedFile: boolean }> {
    if (actor.role !== 'ADMIN' && actor.role !== 'TEACHER') {
      throw ApiError.forbidden('Only Administrators or assigned Teachers can delete class recordings.');
    }

    const existing = await prisma.classRecording.findUnique({
      where: { id: recordingId },
    });
    if (!existing) {
      throw ApiError.notFound('Class recording not found.');
    }

    await assertCourseAccessScope(actor, existing.courseId);

    await prisma.$transaction(async (tx) => {
      await tx.classRecording.delete({ where: { id: recordingId } });
      await tx.auditLog.create({
        data: {
          actorUserId: actor.id,
          action: 'CLASS_RECORDING_DELETED',
          entityType: 'ClassRecording',
          entityId: recordingId,
          beforeDataJson: JSON.stringify({
            courseId: existing.courseId,
            title: existing.title,
            provider: existing.provider,
            youtubeVideoId: existing.youtubeVideoId,
          }),
        },
      });
    });

    let deletedFile = false;
    if (existing.provider === 'LOCAL_VPS') {
      try {
        const fullPath = resolveLocalRecordingPath(existing.youtubeVideoId);
        if (fs.existsSync(fullPath)) {
          fs.unlinkSync(fullPath);
          deletedFile = true;
        }
      } catch {
        // Ignore disk unlink errors if already missing
      }
    }

    return { id: recordingId, deletedFile };
  }

  /**
   * Resolves a LOCAL_VPS recording file on disk after enforcing role & course access permissions.
   */
  static async resolveAccessibleLocalRecording(
    actor: AuthenticatedActor,
    recordingId: string,
    requireDownloadPermission: boolean
  ): Promise<{
    recording: { id: string; title: string; youtubeVideoId: string; courseCode: string };
    filePath: string;
    mimeType: string;
    fileSize: number;
  }> {
    if (requireDownloadPermission && actor.role !== 'ADMIN' && actor.role !== 'TEACHER') {
      throw ApiError.forbidden(
        'Only Administrators and assigned Teachers have permission to download class recordings.'
      );
    }

    const rec = await prisma.classRecording.findUnique({
      where: { id: recordingId },
      include: { course: { select: { code: true } } },
    });

    if (!rec) {
      throw ApiError.notFound('Class recording not found.');
    }

    if (actor.role === 'STUDENT' && rec.status !== 'PUBLISHED') {
      throw ApiError.forbidden('This recording is not published yet.');
    }

    await assertCourseAccessScope(actor, rec.courseId);

    if (rec.provider !== 'LOCAL_VPS') {
      throw ApiError.badRequest(
        'This recording is hosted on YouTube and does not have a local downloadable file.',
        'VALIDATION_ERROR'
      );
    }

    const filePath = resolveLocalRecordingPath(rec.youtubeVideoId);
    if (!fs.existsSync(filePath)) {
      throw ApiError.notFound(
        'Recording video file is missing from server storage (/backend/uploads/recordings).'
      );
    }

    const stat = fs.statSync(filePath);
    return {
      recording: {
        id: rec.id,
        title: rec.title,
        youtubeVideoId: rec.youtubeVideoId,
        courseCode: rec.course.code,
      },
      filePath,
      mimeType: getMimeTypeForRecordingFile(rec.youtubeVideoId),
      fileSize: stat.size,
    };
  }
}

// ----------------------------------------------------------------------------
// CONTROLLER & ROUTER
// ----------------------------------------------------------------------------

export class RecordingsController {
  static list = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const list = await RecordingsService.listRecordings(
      req.user,
      req.query as Record<string, unknown>
    );
    return apiResponse(res, 200, 'Recorded classes retrieved successfully', list);
  });

  static create = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const created = await RecordingsService.createRecording(req.user, req.body);
    return apiResponse(res, 201, 'YouTube class recording registered and validated', created);
  });

  /**
   * Streams raw binary video upload directly into `/backend/uploads/recordings/<fileKey>`.
   * Query params: courseId, title, liveClassId?, durationSeconds?, status?, fileName?
   */
  static uploadLocal = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    if (req.user.role !== 'ADMIN' && req.user.role !== 'TEACHER') {
      throw ApiError.forbidden('Only Administrators or assigned Teachers can upload recordings.');
    }

    const courseId = typeof req.query.courseId === 'string' ? req.query.courseId.trim() : '';
    const title = typeof req.query.title === 'string' ? req.query.title.trim() : '';
    const liveClassId =
      typeof req.query.liveClassId === 'string' && req.query.liveClassId.trim()
        ? req.query.liveClassId.trim()
        : null;
    const durationSeconds = Math.max(0, Math.floor(Number(req.query.durationSeconds || 0) || 0));
    const rawStatus =
      typeof req.query.status === 'string' ? req.query.status.trim().toUpperCase() : 'PUBLISHED';
    const status: CourseStatus =
      rawStatus === 'DRAFT' || rawStatus === 'ARCHIVED' ? rawStatus : 'PUBLISHED';

    if (!courseId || !/^[0-9a-f-]{36}$/i.test(courseId)) {
      throw ApiError.badRequest('Valid courseId UUID query parameter is required.');
    }
    if (title.length < 3 || title.length > 200) {
      throw ApiError.badRequest('Recording title (3-200 chars) query parameter is required.');
    }

    await assertCourseAccessScope(req.user, courseId);

    const rawMime = String(req.headers['content-type'] || 'video/webm')
      .split(';')[0]
      .trim()
      .toLowerCase();
    const rawFileName =
      typeof req.query.fileName === 'string' ? req.query.fileName.trim() : '';
    const extFromName = path.extname(rawFileName).toLowerCase();
    const ext =
      RECORDING_MIME_TO_EXT[rawMime] ||
      (RECORDING_EXT_TO_MIME[extFromName] ? extFromName : null);

    if (!ext) {
      throw ApiError.badRequest(
        'Unsupported video format. Allowed formats: .webm, .mp4, .mkv, .mov, .ogg.'
      );
    }

    const uploadDir = getRecordingsUploadDir();
    fs.mkdirSync(uploadDir, { recursive: true });

    // Compact <=25 char fileKey fits comfortably inside ClassRecording.youtubeVideoId VarChar(32)
    const fileKey = `rec_${crypto.randomBytes(8).toString('hex')}${ext}`;
    const targetPath = path.join(uploadDir, fileKey);

    await new Promise<void>((resolve, reject) => {
      let receivedBytes = 0;
      const writeStream = fs.createWriteStream(targetPath);

      const cleanupAndReject = (err: Error) => {
        writeStream.destroy();
        try {
          if (fs.existsSync(targetPath)) fs.unlinkSync(targetPath);
        } catch {
          // ignore
        }
        reject(err);
      };

      req.on('data', (chunk: Buffer) => {
        receivedBytes += chunk.length;
        if (receivedBytes > MAX_RECORDING_SIZE_BYTES) {
          req.pause();
          cleanupAndReject(
            ApiError.badRequest(
              `Recording exceeds maximum allowed size of ${Math.round(
                MAX_RECORDING_SIZE_BYTES / (1024 * 1024)
              )} MB.`
            )
          );
        }
      });

      req.on('error', (err) => cleanupAndReject(err));
      writeStream.on('error', (err) => cleanupAndReject(err));
      writeStream.on('finish', () => {
        if (receivedBytes === 0) {
          cleanupAndReject(ApiError.badRequest('Uploaded video file is empty.'));
          return;
        }
        resolve();
      });

      req.pipe(writeStream);
    });

    const created = await RecordingsService.createLocalUploadedRecording(req.user, {
      courseId,
      liveClassId,
      title,
      fileKey,
      durationSeconds,
      status,
    });

    return apiResponse(res, 201, 'Class recording uploaded to server storage', created);
  });

  static update = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const updated = await RecordingsService.updateRecording(
      req.user,
      String(req.params.recordingId),
      req.body
    );
    return apiResponse(res, 200, 'Recording updated successfully', updated);
  });

  static updateStatus = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const updated = await RecordingsService.updateRecordingStatus(
      req.user,
      String(req.params.recordingId),
      req.body.status
    );
    return apiResponse(res, 200, 'Recording status updated', updated);
  });

  static remove = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const result = await RecordingsService.deleteRecording(
      req.user,
      String(req.params.recordingId)
    );
    return apiResponse(res, 200, 'Recording deleted successfully', result);
  });

  static stream = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const { filePath, mimeType, fileSize } =
      await RecordingsService.resolveAccessibleLocalRecording(
        req.user,
        String(req.params.recordingId),
        false
      );

    const range = req.headers.range;
    if (range) {
      const parts = range.replace(/bytes=/, '').split('-');
      const start = parseInt(parts[0], 10);
      const end = parts[1] ? parseInt(parts[1], 10) : fileSize - 1;
      if (Number.isNaN(start) || start < 0 || start >= fileSize || end >= fileSize) {
        res.status(416).setHeader('Content-Range', `bytes */${fileSize}`);
        return res.end();
      }
      const chunkSize = end - start + 1;
      res.writeHead(206, {
        'Content-Range': `bytes ${start}-${end}/${fileSize}`,
        'Accept-Ranges': 'bytes',
        'Content-Length': chunkSize,
        'Content-Type': mimeType,
        'Cache-Control': 'private, max-age=3600',
      });
      return fs.createReadStream(filePath, { start, end }).pipe(res);
    }

    res.writeHead(200, {
      'Content-Length': fileSize,
      'Content-Type': mimeType,
      'Accept-Ranges': 'bytes',
      'Cache-Control': 'private, max-age=3600',
    });
    return fs.createReadStream(filePath).pipe(res);
  });

  static download = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const { recording, filePath, mimeType, fileSize } =
      await RecordingsService.resolveAccessibleLocalRecording(
        req.user,
        String(req.params.recordingId),
        true
      );

    const ext = path.extname(recording.youtubeVideoId) || '.webm';
    const safeTitle = recording.title
      .replace(/[^a-zA-Z0-9._-]+/g, '_')
      .replace(/^_+|_+$/g, '')
      .slice(0, 80);
    const downloadFileName = `${recording.courseCode}_${safeTitle || 'recording'}${ext}`;

    res.setHeader('Content-Type', mimeType);
    res.setHeader('Content-Length', String(fileSize));
    res.setHeader(
      'Content-Disposition',
      `attachment; filename="${downloadFileName}"`
    );
    return fs.createReadStream(filePath).pipe(res);
  });

  static saveProgress = catchAsync(async (req: Request, res: Response) => {
    if (!req.user) throw ApiError.unauthorized();
    const saved = await RecordingsService.saveWatchProgress(
      req.user,
      String(req.params.recordingId),
      req.body
    );
    return apiResponse(res, 200, 'Recording watch progress saved', saved);
  });
}

export const recordingsRouter = Router();
recordingsRouter.use(authenticate);

recordingsRouter.get('/', RecordingsController.list);
recordingsRouter.post(
  '/',
  authorizeRoles('ADMIN', 'TEACHER'),
  validateRequest(createRecordingValidation),
  RecordingsController.create
);
recordingsRouter.post(
  '/upload',
  authorizeRoles('ADMIN', 'TEACHER'),
  RecordingsController.uploadLocal
);
recordingsRouter.get(
  '/:recordingId/stream',
  validateRequest(recordingIdParamValidation),
  RecordingsController.stream
);
recordingsRouter.get(
  '/:recordingId/download',
  authorizeRoles('ADMIN', 'TEACHER'),
  validateRequest(recordingIdParamValidation),
  RecordingsController.download
);
recordingsRouter.patch(
  '/:recordingId',
  authorizeRoles('ADMIN', 'TEACHER'),
  validateRequest(updateRecordingValidation),
  RecordingsController.update
);
recordingsRouter.patch(
  '/:recordingId/status',
  authorizeRoles('ADMIN', 'TEACHER'),
  validateRequest(updateRecordingStatusValidation),
  RecordingsController.updateStatus
);
recordingsRouter.delete(
  '/:recordingId',
  authorizeRoles('ADMIN', 'TEACHER'),
  validateRequest(recordingIdParamValidation),
  RecordingsController.remove
);
recordingsRouter.post(
  '/:recordingId/progress',
  authorizeRoles('STUDENT', 'TEACHER', 'ADMIN'),
  validateRequest(saveWatchProgressValidation),
  RecordingsController.saveProgress
);
