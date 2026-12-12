import path from 'path';
import { MaterialCategory, Prisma } from '@prisma/client';
import { prisma } from '../../config/prisma';
import { env } from '../../config/env';
import { AuthenticatedActor } from '../../types/express';
import { ApiError } from '../../utils/ApiError';
import { assertCourseAccessScope } from '../../middlewares/auth.middleware';
import { LocalVpsStorageAdapter } from '../../integrations/storage.adapter';
import { OmnichannelMessagingService } from '../../integrations/messaging.adapter';
import {
  CourseMaterialDto,
  MaterialCategoryType,
  MaterialDownloadPayloadDto,
} from './materials.types';
import { normalizeMaterialCategory } from './materials.validation';

const storageAdapter = new LocalVpsStorageAdapter(
  env.JWT_ACCESS_SECRET,
  env.LOCAL_UPLOAD_DIR
);

export class MaterialsService {
  private static mapMaterial(
    m: {
      id: string;
      courseId: string;
      lessonId: string | null;
      subjectId: string | null;
      category: MaterialCategory;
      title: string;
      description: string | null;
      fileName: string;
      mimeType: string;
      sizeBytes: bigint;
      storageProvider: string;
      storageKey: string;
      uploadedById: string;
      createdAt: Date;
      course?: { code: string; title: string };
      subject?: { id: string; name: string } | null;
    },
    actorId: string
  ): CourseMaterialDto {
    const signedDownloadUrl = storageAdapter.generateSignedDownloadUrl(m.storageKey, actorId);
    return {
      id: m.id,
      courseId: m.courseId,
      courseCode: m.course?.code,
      courseTitle: m.course?.title,
      lessonId: m.lessonId,
      subjectId: m.subjectId,
      subjectName: m.subject?.name || null,
      category: m.category as MaterialCategoryType,
      title: m.title,
      description: m.description,
      fileName: m.fileName,
      mimeType: m.mimeType,
      sizeBytes: Number(m.sizeBytes),
      storageProvider: m.storageProvider,
      uploadedById: m.uploadedById,
      signedDownloadUrl,
      previewUrl: `${signedDownloadUrl}&inline=1`,
      createdAt: m.createdAt.toISOString(),
    };
  }

  /**
   * Lists all materials accessible to the authenticated user across enrolled/assigned courses,
   * supporting search, course, subject, category, PDF-only filter, and sorting.
   */
  static async listAccessibleMaterials(
    actor: AuthenticatedActor,
    rawQuery: Record<string, unknown>
  ): Promise<CourseMaterialDto[]> {
    const where: Prisma.CourseMaterialWhereInput = {};

    if (actor.role === 'STUDENT') {
      where.course = {
        enrollments: {
          some: {
            studentId: actor.id,
            status: { in: ['ACTIVE', 'COMPLETED'] },
          },
        },
      };
    } else if (actor.role === 'TEACHER') {
      where.course = {
        teacherAssignments: {
          some: {
            teacherId: actor.id,
            status: 'ACTIVE',
          },
        },
      };
    }

    if (typeof rawQuery.courseId === 'string' && rawQuery.courseId.trim()) {
      where.courseId = rawQuery.courseId.trim();
    }
    if (typeof rawQuery.subjectId === 'string' && rawQuery.subjectId.trim()) {
      where.subjectId = rawQuery.subjectId.trim();
    }
    if (typeof rawQuery.category === 'string' && rawQuery.category.trim()) {
      where.category = normalizeMaterialCategory(rawQuery.category) as MaterialCategory;
    }
    if (rawQuery.pdfOnly === 'true' || rawQuery.pdfOnly === true) {
      where.OR = [
        { mimeType: { contains: 'pdf' } },
        { fileName: { endsWith: '.pdf' } },
      ];
    }
    if (typeof rawQuery.search === 'string' && rawQuery.search.trim()) {
      const q = rawQuery.search.trim();
      where.AND = [
        {
          OR: [
            { title: { contains: q } },
            { fileName: { contains: q } },
            { description: { contains: q } },
          ],
        },
      ];
    }

    const sort = typeof rawQuery.sort === 'string' ? rawQuery.sort : 'newest';
    const orderBy: Prisma.CourseMaterialOrderByWithRelationInput =
      sort === 'oldest'
        ? { createdAt: 'asc' }
        : sort === 'title_asc'
        ? { title: 'asc' }
        : sort === 'size_desc'
        ? { sizeBytes: 'desc' }
        : { createdAt: 'desc' };

    const records = await prisma.courseMaterial.findMany({
      where,
      include: {
        course: { select: { code: true, title: true } },
        subject: { select: { id: true, name: true } },
      },
      orderBy,
      take: 250,
    });

    return records.map((m) => this.mapMaterial(m, actor.id));
  }

  static async listMaterialsForCourse(
    actor: AuthenticatedActor,
    courseId: string
  ): Promise<CourseMaterialDto[]> {
    await assertCourseAccessScope(actor, courseId);

    const records = await prisma.courseMaterial.findMany({
      where: { courseId },
      include: {
        course: { select: { code: true, title: true } },
        subject: { select: { id: true, name: true } },
      },
      orderBy: { createdAt: 'desc' },
    });

    return records.map((m) => this.mapMaterial(m, actor.id));
  }

  static async createCourseMaterial(
    actor: AuthenticatedActor,
    courseId: string,
    payload: {
      lessonId?: string | null;
      subjectId?: string | null;
      category?: MaterialCategoryType;
      title: string;
      description?: string;
      fileName: string;
      mimeType: string;
      sizeBytes: number;
      fileBase64?: string | null;
    }
  ): Promise<{ material: CourseMaterialDto; uploadTicket: { uploadToken: string; expiresAt: string } }> {
    if (actor.role !== 'ADMIN' && actor.role !== 'TEACHER') {
      throw ApiError.forbidden('Only Administrators or assigned Teachers can upload course materials.');
    }

    await assertCourseAccessScope(actor, courseId);

    const ticket = storageAdapter.authorizeUpload({
      courseId,
      lessonId: payload.lessonId,
      fileName: payload.fileName,
      mimeType: payload.mimeType,
      sizeBytes: payload.sizeBytes,
    });

    if (payload.fileBase64) {
      storageAdapter.saveUploadedFileBuffer(ticket.storageKey, payload.fileBase64);
    }

    const created = await prisma.$transaction(async (tx) => {
      const mat = await tx.courseMaterial.create({
        data: {
          courseId,
          lessonId: payload.lessonId || null,
          subjectId: payload.subjectId || null,
          category: normalizeMaterialCategory(payload.category) as MaterialCategory,
          title: payload.title,
          description: payload.description || null,
          fileName: ticket.sanitizedFileName,
          mimeType: payload.mimeType,
          sizeBytes: BigInt(payload.sizeBytes),
          storageProvider: ticket.storageProvider,
          storageKey: ticket.storageKey,
          uploadedById: actor.id,
        },
        include: {
          course: { select: { code: true, title: true } },
          subject: { select: { id: true, name: true } },
        },
      });

      await tx.auditLog.create({
        data: {
          actorUserId: actor.id,
          action: 'COURSE_MATERIAL_UPLOADED',
          entityType: 'CourseMaterial',
          entityId: mat.id,
          afterDataJson: JSON.stringify({
            courseId,
            subjectId: mat.subjectId,
            category: mat.category,
            title: mat.title,
            fileName: mat.fileName,
            sizeBytes: payload.sizeBytes,
            savedToDisk: Boolean(payload.fileBase64),
          }),
        },
      });

      return mat;
    });

    await OmnichannelMessagingService.dispatchToCourseCohort({
      actorId: actor.id,
      courseId,
      eventType: 'STUDY_MATERIAL_UPLOADED',
      title: `New Study Material: ${created.title}`,
      body: `A new learning material (${created.fileName}) has been uploaded. Open PDF Downloads to view or download it.`,
    });

    return {
      material: this.mapMaterial(created, actor.id),
      uploadTicket: {
        uploadToken: ticket.uploadToken,
        expiresAt: ticket.expiresAt,
      },
    };
  }

  static async getMaterialDownloadPayload(
    actor: AuthenticatedActor,
    materialId: string
  ): Promise<MaterialDownloadPayloadDto> {
    const mat = await prisma.courseMaterial.findUnique({
      where: { id: materialId },
      include: {
        course: { select: { id: true, code: true, title: true } },
      },
    });

    if (!mat) {
      throw ApiError.notFound('Study material not found.');
    }

    await assertCourseAccessScope(actor, mat.courseId);

    const diskBuffer = storageAdapter.readUploadedFileBuffer(mat.storageKey);
    if (!diskBuffer) {
      throw ApiError.notFound(
        `Binary file "${mat.fileName}" was not found on server disk storage. Please upload the actual file via the Course Materials uploader.`
      );
    }

    const uploader = await prisma.user.findUnique({
      where: { id: mat.uploadedById },
      select: { fullName: true },
    });

    await prisma.auditLog.create({
      data: {
        actorUserId: actor.id,
        action: 'COURSE_MATERIAL_DOWNLOADED',
        entityType: 'CourseMaterial',
        entityId: mat.id,
        afterDataJson: JSON.stringify({
          courseId: mat.courseId,
          fileName: mat.fileName,
        }),
      },
    });

    const fileBase64 = diskBuffer.toString('base64');

    const studyGuideText = [
      `Course: ${mat.course.code} — ${mat.course.title}`,
      `Material Title: ${mat.title}`,
      `File Name: ${mat.fileName} (${mat.mimeType})`,
      `Author: ${uploader?.fullName || 'Course Instructor'}`,
      `Description: ${mat.description || ''}`,
    ].join('\n');

    return {
      id: mat.id,
      courseId: mat.courseId,
      courseCode: mat.course.code,
      courseTitle: mat.course.title,
      title: mat.title,
      description: mat.description,
      fileName: mat.fileName,
      mimeType: mat.mimeType,
      sizeBytes: Number(mat.sizeBytes),
      fileBase64,
      studyGuideText,
      downloadedAt: new Date().toISOString(),
    };
  }

  static streamSignedMaterial(query: Record<string, unknown>): {
    fileName: string;
    mimeType: string;
    buffer: Buffer;
    inline: boolean;
  } {
    const key = String(query.key || '');
    const uid = String(query.uid || '');
    const exp = Number(query.exp || 0);
    const sig = String(query.sig || '');
    const inline = query.inline === '1' || query.inline === 'true';

    if (!storageAdapter.verifySignedDownloadUrl(key, uid, exp, sig)) {
      throw ApiError.forbidden('Signed material download link is invalid or expired.');
    }

    const fileName = path.basename(key) || 'study-material.bin';
    const diskBuf = storageAdapter.readUploadedFileBuffer(key);
    if (!diskBuf) {
      throw ApiError.notFound(
        `Binary file "${fileName}" was not found on server disk storage. Please upload the actual file via the Course Materials uploader.`
      );
    }

    const ext = path.extname(fileName).toLowerCase();
    const mimeMap: Record<string, string> = {
      '.pdf': 'application/pdf',
      '.pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      '.docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      '.xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      '.zip': 'application/zip',
      '.png': 'image/png',
      '.jpg': 'image/jpeg',
      '.jpeg': 'image/jpeg',
      '.webp': 'image/webp',
      '.mp4': 'video/mp4',
    };
    return {
      fileName,
      mimeType: mimeMap[ext] || 'application/octet-stream',
      buffer: diskBuf,
      inline,
    };
  }
}
