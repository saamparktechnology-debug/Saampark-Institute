import { Request, Response, NextFunction, Router } from 'express';
import { Prisma } from '@prisma/client';
import { prisma } from '../../config/prisma';
import { env } from '../../config/env';
import { ApiError } from '../../utils/ApiError';
import { apiResponse } from '../../utils/apiResponse';
import { catchAsync } from '../../utils/catchAsync';
import { buildPaginationMeta } from '../../utils/pagination';
import { CertificatesService } from '../certificates/certificates.module';

// ----------------------------------------------------------------------------
// PURE HELPERS (PAYMENT BREAKDOWN, TAX METADATA & SUPPORTED METHODS)
// ----------------------------------------------------------------------------

const UUID_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export function isUuid(value: string): boolean {
  return UUID_REGEX.test(value.trim());
}

export interface PublicInstallmentBreakdownItem {
  sequenceNumber: number;
  amount: string;
  dueDescription: string;
}

/**
 * Splits a plan total into exact paise/cent-accurate installments,
 * assigning any rounding remainder to the 1st installment (matches C-009 / C-027).
 */
export function buildInstallmentBreakdown(
  totalAmountInput: number | string,
  installmentCountInput: number
): PublicInstallmentBreakdownItem[] {
  const count = Math.max(1, Math.floor(Number(installmentCountInput) || 1));
  const totalPaise = Math.round(Number(totalAmountInput) * 100);
  const basePaise = Math.floor(totalPaise / count);
  const remainderPaise = totalPaise - basePaise * count;

  const items: PublicInstallmentBreakdownItem[] = [];
  for (let i = 1; i <= count; i++) {
    const paise = i === 1 ? basePaise + remainderPaise : basePaise;
    items.push({
      sequenceNumber: i,
      amount: (paise / 100).toFixed(2),
      dueDescription:
        i === 1
          ? 'Due at enrollment (unlocks immediate course access)'
          : `Due ${(i - 1) * 30} days after enrollment`,
    });
  }
  return items;
}

export interface PublicTaxBreakdown {
  sacCode: string;
  gstRatePercent: number;
  taxableValue: string;
  gstAmount: string;
  totalAmount: string;
  currency: string;
  instituteState: string;
  pricingMode: 'GST_INCLUSIVE';
}

export function buildTaxBreakdown(
  totalAmountInput: number | string,
  currency = 'INR',
  gstRatePercent = 18
): PublicTaxBreakdown {
  const total = Number(totalAmountInput) || 0;
  const taxable = total / (1 + gstRatePercent / 100);
  const gst = total - taxable;

  return {
    sacCode: env.INSTITUTE_SAC_CODE || '999293',
    gstRatePercent,
    taxableValue: taxable.toFixed(2),
    gstAmount: gst.toFixed(2),
    totalAmount: total.toFixed(2),
    currency,
    instituteState: env.INSTITUTE_STATE || 'West Bengal',
    pricingMode: 'GST_INCLUSIVE',
  };
}

export interface PublicPaymentMethodInfo {
  code: string;
  label: string;
  provider: string;
  supportedModes: string[];
  instantActivation: boolean;
  description: string;
}

export function getSupportedPaymentMethods(): {
  gateway: string;
  currency: string;
  checkoutReady: boolean;
  methods: PublicPaymentMethodInfo[];
} {
  const isLiveOrConfigured = Boolean(
    env.RAZORPAY_KEY_ID && !env.RAZORPAY_KEY_ID.includes('PLACEHOLDER')
  );

  return {
    gateway: 'RAZORPAY',
    currency: 'INR',
    checkoutReady: isLiveOrConfigured,
    methods: [
      {
        code: 'UPI',
        label: 'UPI (Instant Pay)',
        provider: 'RAZORPAY',
        supportedModes: ['GPay', 'PhonePe', 'Paytm', 'BHIM', 'UPI QR / ID'],
        instantActivation: true,
        description: 'Zero-fee instant UPI payment with immediate course activation.',
      },
      {
        code: 'CARD',
        label: 'Credit & Debit Cards',
        provider: 'RAZORPAY',
        supportedModes: ['Visa', 'Mastercard', 'RuPay', 'Maestro'],
        instantActivation: true,
        description: 'All major domestic and international credit and debit cards supported.',
      },
      {
        code: 'NETBANKING',
        label: 'NetBanking',
        provider: 'RAZORPAY',
        supportedModes: ['SBI', 'HDFC', 'ICICI', 'Axis', 'Kotak', '50+ Indian Banks'],
        instantActivation: true,
        description: 'Direct online bank transfer across all major Indian banks.',
      },
      {
        code: 'WALLET',
        label: 'Digital Wallets',
        provider: 'RAZORPAY',
        supportedModes: ['Paytm', 'PhonePe', 'Amazon Pay', 'Mobikwik', 'Freecharge'],
        instantActivation: true,
        description: 'Pay quickly using supported Indian digital wallets.',
      },
      {
        code: 'EMI',
        label: 'Card EMI & Installment Plans',
        provider: 'RAZORPAY',
        supportedModes: ['Course Installment Plans', 'Bank Credit Card EMI'],
        instantActivation: true,
        description:
          'Split course fees into institute installment plans or eligible bank card EMIs.',
      },
      {
        code: 'INSTITUTE_WALLET',
        label: 'Saampark Referral Wallet Credits',
        provider: 'WALLET',
        supportedModes: ['Referral Rewards Balance'],
        instantActivation: true,
        description:
          'Apply earned Saampark referral wallet credits toward course enrollment fees.',
      },
    ],
  };
}

function parsePositiveInt(raw: unknown, fallback: number, max: number): number {
  const parsed = Number(raw);
  if (!Number.isFinite(parsed) || parsed <= 0) return fallback;
  return Math.min(Math.floor(parsed), max);
}

// ----------------------------------------------------------------------------
// PUBLIC WEBSITE SERVICE (UNAUTHENTICATED, READ-ONLY, STRICT ZERO-PII)
// ----------------------------------------------------------------------------

export class PublicWebsiteService {
  /**
   * High-level public institute overview, live metrics, and accepted payment methods.
   */
  static async getOverview() {
    const now = new Date();

    const [
      publishedCoursesCount,
      activeCategoriesCount,
      activeTeachersCount,
      totalEnrollmentsCount,
      certificatesIssuedCount,
      upcomingLiveClassesCount,
    ] = await Promise.all([
      prisma.course.count({ where: { status: 'PUBLISHED' } }),
      prisma.courseCategory.count({ where: { isActive: true } }),
      prisma.user.count({ where: { role: 'TEACHER', status: 'ACTIVE' } }),
      prisma.enrollment.count({
        where: { status: { in: ['ACTIVE', 'COMPLETED'] } },
      }),
      prisma.certificate.count({ where: { status: 'ISSUED' } }),
      prisma.liveClass.count({
        where: {
          status: { in: ['SCHEDULED', 'LIVE'] },
          scheduledEndAt: { gte: now },
          course: { status: 'PUBLISHED' },
        },
      }),
    ]);

    return {
      institute: {
        name: 'Saampark Institute Private Limited',
        shortName: 'Saampark Institute',
        defaultCurrency: 'INR',
        defaultTimezone: env.DEFAULT_TIMEZONE || 'Asia/Kolkata',
        state: env.INSTITUTE_STATE || 'West Bengal',
        sacCode: env.INSTITUTE_SAC_CODE || '999293',
      },
      stats: {
        publishedCoursesCount,
        activeCategoriesCount,
        activeTeachersCount,
        totalEnrollmentsCount,
        certificatesIssuedCount,
        upcomingLiveClassesCount,
      },
      paymentMethods: getSupportedPaymentMethods(),
    };
  }

  /**
   * Lists all active course categories along with live published course counts.
   */
  static async listCategories() {
    const categories = await prisma.courseCategory.findMany({
      where: { isActive: true },
      select: {
        id: true,
        name: true,
        slug: true,
        description: true,
        courses: {
          where: { status: 'PUBLISHED' },
          select: { id: true },
        },
      },
      orderBy: { name: 'asc' },
    });

    return categories.map((cat) => ({
      id: cat.id,
      name: cat.name,
      slug: cat.slug,
      description: cat.description,
      publishedCoursesCount: cat.courses.length,
    }));
  }

  /**
   * Public catalog of PUBLISHED courses with filtering, search, sorting, and pagination.
   */
  static async listCourses(query: Record<string, unknown>) {
    const page = parsePositiveInt(query.page, 1, 500);
    const limit = parsePositiveInt(query.limit, 12, 50);
    const skip = (page - 1) * limit;

    const categoryFilter =
      typeof query.category === 'string' && query.category.trim().length > 0
        ? query.category.trim()
        : null;
    const levelFilter =
      typeof query.level === 'string' && query.level.trim().length > 0
        ? query.level.trim()
        : null;
    const languageFilter =
      typeof query.language === 'string' && query.language.trim().length > 0
        ? query.language.trim()
        : null;
    const searchFilter =
      typeof query.search === 'string' && query.search.trim().length > 0
        ? query.search.trim()
        : null;
    const hasInstallments =
      typeof query.hasInstallments === 'string' &&
      query.hasInstallments.toLowerCase() === 'true';
    const sort =
      typeof query.sort === 'string' ? query.sort.trim().toLowerCase() : 'newest';

    const where: Prisma.CourseWhereInput = {
      status: 'PUBLISHED',
    };

    if (categoryFilter) {
      if (isUuid(categoryFilter)) {
        where.categoryId = categoryFilter;
      } else {
        where.category = { slug: categoryFilter, isActive: true };
      }
    }

    if (levelFilter) {
      where.level = levelFilter;
    }

    if (languageFilter) {
      where.language = languageFilter;
    }

    if (hasInstallments) {
      where.paymentPlanTemplates = {
        some: {
          isActive: true,
          planType: 'INSTALLMENT',
        },
      };
    }

    if (searchFilter) {
      where.OR = [
        { title: { contains: searchFilter } },
        { code: { contains: searchFilter } },
        { shortDescription: { contains: searchFilter } },
      ];
    }

    let orderBy: Prisma.CourseOrderByWithRelationInput = { publishedAt: 'desc' };
    if (sort === 'price_asc') {
      orderBy = { basePrice: 'asc' };
    } else if (sort === 'price_desc') {
      orderBy = { basePrice: 'desc' };
    } else if (sort === 'popular') {
      orderBy = { enrollments: { _count: 'desc' } };
    } else if (sort === 'title_asc') {
      orderBy = { title: 'asc' };
    }

    const [total, courses] = await Promise.all([
      prisma.course.count({ where }),
      prisma.course.findMany({
        where,
        skip,
        take: limit,
        orderBy,
        select: {
          id: true,
          code: true,
          title: true,
          slug: true,
          shortDescription: true,
          thumbnailUrl: true,
          level: true,
          language: true,
          basePrice: true,
          currency: true,
          minAttendancePercent: true,
          minPassMarksPercent: true,
          publishedAt: true,
          category: {
            select: {
              id: true,
              name: true,
              slug: true,
            },
          },
          teacherAssignments: {
            where: {
              status: 'ACTIVE',
              teacher: { status: 'ACTIVE' },
            },
            orderBy: { assignedAt: 'asc' },
            select: {
              assignmentRole: true,
              teacher: {
                select: {
                  id: true,
                  fullName: true,
                  avatarUrl: true,
                  teacherProfile: {
                    select: {
                      teacherCode: true,
                      qualification: true,
                      specialization: true,
                    },
                  },
                },
              },
            },
          },
          paymentPlanTemplates: {
            where: { isActive: true },
            orderBy: [{ planType: 'asc' }, { installmentCount: 'asc' }],
            select: {
              id: true,
              name: true,
              planType: true,
              installmentCount: true,
              totalAmount: true,
              currency: true,
              gracePeriodDays: true,
            },
          },
          sections: {
            select: {
              id: true,
              lessons: {
                select: {
                  id: true,
                  durationSeconds: true,
                  isPreview: true,
                },
              },
            },
          },
          subjects: {
            where: { isArchived: false },
            select: { id: true },
          },
          _count: {
            select: {
              enrollments: true,
            },
          },
        },
      }),
    ]);

    const items = courses.map((c) => {
      const lessonCount = c.sections.reduce((acc, s) => acc + s.lessons.length, 0);
      const previewLessonCount = c.sections.reduce(
        (acc, s) => acc + s.lessons.filter((l) => l.isPreview).length,
        0
      );
      const totalDurationSeconds = c.sections.reduce(
        (acc, s) => acc + s.lessons.reduce((sum, l) => sum + l.durationSeconds, 0),
        0
      );

      const installmentPlans = c.paymentPlanTemplates.filter(
        (p) => p.planType === 'INSTALLMENT'
      );
      const startingInstallmentAmounts = c.paymentPlanTemplates.map((p) => {
        const first = buildInstallmentBreakdown(
          p.totalAmount.toFixed(2),
          p.installmentCount
        )[0];
        return Number(first.amount);
      });
      const startingFromAmount =
        startingInstallmentAmounts.length > 0
          ? Math.min(...startingInstallmentAmounts).toFixed(2)
          : c.basePrice.toFixed(2);

      return {
        id: c.id,
        code: c.code,
        title: c.title,
        slug: c.slug,
        shortDescription: c.shortDescription,
        thumbnailUrl: c.thumbnailUrl,
        level: c.level,
        language: c.language,
        basePrice: c.basePrice.toFixed(2),
        currency: c.currency,
        minAttendancePercent: Number(c.minAttendancePercent),
        minPassMarksPercent: Number(c.minPassMarksPercent),
        publishedAt: c.publishedAt ? c.publishedAt.toISOString() : null,
        category: c.category,
        teachers: c.teacherAssignments.map((ta) => ({
          id: ta.teacher.id,
          fullName: ta.teacher.fullName,
          avatarUrl: ta.teacher.avatarUrl,
          assignmentRole: ta.assignmentRole,
          teacherCode: ta.teacher.teacherProfile?.teacherCode || null,
          qualification: ta.teacher.teacherProfile?.qualification || null,
          specialization: ta.teacher.teacherProfile?.specialization || null,
        })),
        paymentPlansSummary: {
          count: c.paymentPlanTemplates.length,
          hasInstallmentPlan: installmentPlans.length > 0,
          maxInstallments:
            installmentPlans.length > 0
              ? Math.max(...installmentPlans.map((p) => p.installmentCount))
              : 1,
          startingFromAmount,
          plans: c.paymentPlanTemplates.map((p) => ({
            id: p.id,
            name: p.name,
            planType: p.planType,
            installmentCount: p.installmentCount,
            totalAmount: p.totalAmount.toFixed(2),
            currency: p.currency,
          })),
        },
        stats: {
          sectionCount: c.sections.length,
          lessonCount,
          previewLessonCount,
          totalDurationSeconds,
          subjectCount: c.subjects.length,
          enrolledStudentsCount: c._count.enrollments,
        },
      };
    });

    return {
      items,
      meta: buildPaginationMeta(page, limit, total),
    };
  }

  /**
   * Resolves a PUBLISHED course by slug, UUID id, or course code.
   */
  private static async resolvePublishedCourseId(slugOrId: string): Promise<string> {
    const clean = decodeURIComponent(slugOrId).trim();
    if (!clean) {
      throw ApiError.notFound('Course not found.');
    }

    const found = await prisma.course.findFirst({
      where: {
        status: 'PUBLISHED',
        OR: isUuid(clean)
          ? [{ id: clean }, { slug: clean }]
          : [{ slug: clean }, { code: clean.toUpperCase() }],
      },
      select: { id: true },
    });

    if (!found) {
      throw ApiError.notFound('Published course not found.');
    }
    return found.id;
  }

  /**
   * Full public course detail page payload (metadata, curriculum, syllabus, teachers,
   * payment plans + supported methods, and upcoming live class preview).
   */
  static async getCourseDetail(slugOrId: string) {
    const courseId = await PublicWebsiteService.resolvePublishedCourseId(slugOrId);
    const now = new Date();

    const course = await prisma.course.findFirst({
      where: { id: courseId, status: 'PUBLISHED' },
      select: {
        id: true,
        code: true,
        title: true,
        slug: true,
        shortDescription: true,
        description: true,
        thumbnailUrl: true,
        level: true,
        language: true,
        basePrice: true,
        currency: true,
        minAttendancePercent: true,
        minPassMarksPercent: true,
        publishedAt: true,
        category: {
          select: {
            id: true,
            name: true,
            slug: true,
            description: true,
          },
        },
        teacherAssignments: {
          where: {
            status: 'ACTIVE',
            teacher: { status: 'ACTIVE' },
          },
          orderBy: { assignedAt: 'asc' },
          select: {
            assignmentRole: true,
            teacher: {
              select: {
                id: true,
                fullName: true,
                avatarUrl: true,
                teacherProfile: {
                  select: {
                    teacherCode: true,
                    qualification: true,
                    specialization: true,
                    biography: true,
                  },
                },
              },
            },
          },
        },
        sections: {
          orderBy: { sortOrder: 'asc' },
          select: {
            id: true,
            title: true,
            description: true,
            sortOrder: true,
            lessons: {
              orderBy: { sortOrder: 'asc' },
              select: {
                id: true,
                title: true,
                contentType: true,
                durationSeconds: true,
                sortOrder: true,
                isPreview: true,
              },
            },
          },
        },
        subjects: {
          where: { isArchived: false },
          orderBy: { name: 'asc' },
          select: {
            id: true,
            name: true,
            code: true,
            description: true,
            syllabus: true,
            chapters: {
              where: { isArchived: false },
              orderBy: { sortOrder: 'asc' },
              select: {
                id: true,
                title: true,
                description: true,
                sortOrder: true,
                topics: {
                  where: { isArchived: false },
                  orderBy: { createdAt: 'asc' },
                  select: {
                    id: true,
                    title: true,
                    learningObjectives: true,
                  },
                },
              },
            },
          },
        },
        paymentPlanTemplates: {
          where: { isActive: true },
          orderBy: [{ planType: 'asc' }, { installmentCount: 'asc' }],
          select: {
            id: true,
            name: true,
            planType: true,
            installmentCount: true,
            totalAmount: true,
            currency: true,
            gracePeriodDays: true,
          },
        },
        liveClasses: {
          where: {
            status: { in: ['SCHEDULED', 'LIVE'] },
            scheduledEndAt: { gte: now },
          },
          orderBy: { scheduledStartAt: 'asc' },
          take: 5,
          select: {
            id: true,
            title: true,
            description: true,
            batchLabel: true,
            scheduledStartAt: true,
            scheduledEndAt: true,
            status: true,
            subject: {
              select: { id: true, name: true, code: true },
            },
            teacher: {
              select: { id: true, fullName: true },
            },
          },
        },
        _count: {
          select: {
            enrollments: true,
            materials: true,
            exams: true,
            assignments: true,
          },
        },
      },
    });

    if (!course) {
      throw ApiError.notFound('Published course not found.');
    }

    const lessonCount = course.sections.reduce((acc, s) => acc + s.lessons.length, 0);
    const previewLessonCount = course.sections.reduce(
      (acc, s) => acc + s.lessons.filter((l) => l.isPreview).length,
      0
    );
    const totalDurationSeconds = course.sections.reduce(
      (acc, s) => acc + s.lessons.reduce((sum, l) => sum + l.durationSeconds, 0),
      0
    );

    const paymentPlans = course.paymentPlanTemplates.map((plan) => ({
      id: plan.id,
      name: plan.name,
      planType: plan.planType,
      installmentCount: plan.installmentCount,
      totalAmount: plan.totalAmount.toFixed(2),
      currency: plan.currency,
      gracePeriodDays: plan.gracePeriodDays,
      taxBreakdown: buildTaxBreakdown(plan.totalAmount.toFixed(2), plan.currency),
      installmentBreakdown: buildInstallmentBreakdown(
        plan.totalAmount.toFixed(2),
        plan.installmentCount
      ),
    }));

    return {
      id: course.id,
      code: course.code,
      title: course.title,
      slug: course.slug,
      shortDescription: course.shortDescription,
      description: course.description,
      thumbnailUrl: course.thumbnailUrl,
      level: course.level,
      language: course.language,
      basePrice: course.basePrice.toFixed(2),
      currency: course.currency,
      taxBreakdown: buildTaxBreakdown(course.basePrice.toFixed(2), course.currency),
      certificationCriteria: {
        minAttendancePercent: Number(course.minAttendancePercent),
        minPassMarksPercent: Number(course.minPassMarksPercent),
        verifiableCertificate: true,
      },
      publishedAt: course.publishedAt ? course.publishedAt.toISOString() : null,
      category: course.category,
      teachers: course.teacherAssignments.map((ta) => ({
        id: ta.teacher.id,
        fullName: ta.teacher.fullName,
        avatarUrl: ta.teacher.avatarUrl,
        assignmentRole: ta.assignmentRole,
        teacherCode: ta.teacher.teacherProfile?.teacherCode || null,
        qualification: ta.teacher.teacherProfile?.qualification || null,
        specialization: ta.teacher.teacherProfile?.specialization || null,
        biography: ta.teacher.teacherProfile?.biography || null,
      })),
      curriculum: {
        totalSections: course.sections.length,
        totalLessons: lessonCount,
        previewLessonsCount: previewLessonCount,
        totalDurationSeconds,
        sections: course.sections.map((s) => ({
          id: s.id,
          title: s.title,
          description: s.description,
          sortOrder: s.sortOrder,
          lessonCount: s.lessons.length,
          durationSeconds: s.lessons.reduce((sum, l) => sum + l.durationSeconds, 0),
          lessons: s.lessons.map((l) => ({
            id: l.id,
            title: l.title,
            contentType: l.contentType,
            durationSeconds: l.durationSeconds,
            sortOrder: l.sortOrder,
            isPreview: l.isPreview,
          })),
        })),
      },
      syllabus: course.subjects.map((sub) => ({
        id: sub.id,
        name: sub.name,
        code: sub.code,
        description: sub.description,
        syllabus: sub.syllabus,
        chapters: sub.chapters.map((ch) => ({
          id: ch.id,
          title: ch.title,
          description: ch.description,
          sortOrder: ch.sortOrder,
          topics: ch.topics,
        })),
      })),
      paymentOptions: {
        plans: paymentPlans,
        supportedMethods: getSupportedPaymentMethods(),
      },
      upcomingLiveClasses: course.liveClasses.map((lc) => ({
        id: lc.id,
        title: lc.title,
        description: lc.description,
        batchLabel: lc.batchLabel,
        scheduledStartAt: lc.scheduledStartAt.toISOString(),
        scheduledEndAt: lc.scheduledEndAt.toISOString(),
        status: lc.status,
        subject: lc.subject,
        teacherName: lc.teacher.fullName,
      })),
      stats: {
        sectionCount: course.sections.length,
        lessonCount,
        previewLessonCount,
        totalDurationSeconds,
        subjectCount: course.subjects.length,
        studyMaterialsCount: course._count.materials,
        examsCount: course._count.exams,
        assignmentsCount: course._count.assignments,
        enrolledStudentsCount: course._count.enrollments,
        upcomingLiveClassesCount: course.liveClasses.length,
      },
    };
  }

  /**
   * Dedicated public curriculum & syllabus outline endpoint for a published course.
   */
  static async getCourseCurriculum(slugOrId: string) {
    const detail = await PublicWebsiteService.getCourseDetail(slugOrId);
    return {
      course: {
        id: detail.id,
        code: detail.code,
        title: detail.title,
        slug: detail.slug,
        level: detail.level,
        language: detail.language,
      },
      curriculum: detail.curriculum,
      syllabus: detail.syllabus,
    };
  }

  /**
   * Dedicated public payment plans, installment schedules, GST breakdown, and supported payment methods for a course.
   */
  static async getCoursePaymentMethods(slugOrId: string) {
    const courseId = await PublicWebsiteService.resolvePublishedCourseId(slugOrId);

    const course = await prisma.course.findFirst({
      where: { id: courseId, status: 'PUBLISHED' },
      select: {
        id: true,
        code: true,
        title: true,
        slug: true,
        basePrice: true,
        currency: true,
        paymentPlanTemplates: {
          where: { isActive: true },
          orderBy: [{ planType: 'asc' }, { installmentCount: 'asc' }],
          select: {
            id: true,
            name: true,
            planType: true,
            installmentCount: true,
            totalAmount: true,
            currency: true,
            gracePeriodDays: true,
          },
        },
      },
    });

    if (!course) {
      throw ApiError.notFound('Published course not found.');
    }

    const plans = course.paymentPlanTemplates.map((plan) => ({
      id: plan.id,
      name: plan.name,
      planType: plan.planType,
      installmentCount: plan.installmentCount,
      totalAmount: plan.totalAmount.toFixed(2),
      currency: plan.currency,
      gracePeriodDays: plan.gracePeriodDays,
      taxBreakdown: buildTaxBreakdown(plan.totalAmount.toFixed(2), plan.currency),
      installmentBreakdown: buildInstallmentBreakdown(
        plan.totalAmount.toFixed(2),
        plan.installmentCount
      ),
    }));

    return {
      course: {
        id: course.id,
        code: course.code,
        title: course.title,
        slug: course.slug,
        basePrice: course.basePrice.toFixed(2),
        currency: course.currency,
      },
      baseTaxBreakdown: buildTaxBreakdown(course.basePrice.toFixed(2), course.currency),
      paymentPlans: plans,
      supportedPaymentMethods: getSupportedPaymentMethods(),
    };
  }

  /**
   * Public directory of ACTIVE teachers with strictly sanitized profile fields and published courses.
   */
  static async listTeachers(query: Record<string, unknown>) {
    const page = parsePositiveInt(query.page, 1, 500);
    const limit = parsePositiveInt(query.limit, 12, 50);
    const skip = (page - 1) * limit;

    const searchFilter =
      typeof query.search === 'string' && query.search.trim().length > 0
        ? query.search.trim()
        : null;
    const specializationFilter =
      typeof query.specialization === 'string' && query.specialization.trim().length > 0
        ? query.specialization.trim()
        : null;

    const where: Prisma.UserWhereInput = {
      role: 'TEACHER',
      status: 'ACTIVE',
    };

    if (searchFilter) {
      where.OR = [
        { fullName: { contains: searchFilter } },
        { teacherProfile: { specialization: { contains: searchFilter } } },
        { teacherProfile: { qualification: { contains: searchFilter } } },
      ];
    }

    if (specializationFilter) {
      where.teacherProfile = {
        specialization: { contains: specializationFilter },
      };
    }

    const [total, teachers] = await Promise.all([
      prisma.user.count({ where }),
      prisma.user.findMany({
        where,
        skip,
        take: limit,
        orderBy: { fullName: 'asc' },
        select: {
          id: true,
          fullName: true,
          avatarUrl: true,
          teacherProfile: {
            select: {
              teacherCode: true,
              qualification: true,
              specialization: true,
              biography: true,
            },
          },
          teacherAssignments: {
            where: {
              status: 'ACTIVE',
              course: { status: 'PUBLISHED' },
            },
            orderBy: { assignedAt: 'desc' },
            select: {
              assignmentRole: true,
              course: {
                select: {
                  id: true,
                  code: true,
                  title: true,
                  slug: true,
                  thumbnailUrl: true,
                  level: true,
                  language: true,
                  basePrice: true,
                  currency: true,
                },
              },
            },
          },
        },
      }),
    ]);

    const items = teachers.map((t) => ({
      id: t.id,
      fullName: t.fullName,
      avatarUrl: t.avatarUrl,
      teacherCode: t.teacherProfile?.teacherCode || null,
      qualification: t.teacherProfile?.qualification || null,
      specialization: t.teacherProfile?.specialization || null,
      biography: t.teacherProfile?.biography || null,
      publishedCoursesCount: t.teacherAssignments.length,
      courses: t.teacherAssignments.map((a) => ({
        id: a.course.id,
        code: a.course.code,
        title: a.course.title,
        slug: a.course.slug,
        thumbnailUrl: a.course.thumbnailUrl,
        level: a.course.level,
        language: a.course.language,
        basePrice: a.course.basePrice.toFixed(2),
        currency: a.course.currency,
        assignmentRole: a.assignmentRole,
      })),
    }));

    return {
      items,
      meta: buildPaginationMeta(page, limit, total),
    };
  }

  /**
   * Public individual teacher profile lookup by User UUID or teacherCode.
   */
  static async getTeacherProfile(teacherIdOrCode: string) {
    const clean = decodeURIComponent(teacherIdOrCode).trim();
    if (!clean) {
      throw ApiError.notFound('Teacher profile not found.');
    }

    const teacher = await prisma.user.findFirst({
      where: {
        role: 'TEACHER',
        status: 'ACTIVE',
        OR: isUuid(clean)
          ? [{ id: clean }]
          : [{ teacherProfile: { teacherCode: clean.toUpperCase() } }],
      },
      select: {
        id: true,
        fullName: true,
        avatarUrl: true,
        teacherProfile: {
          select: {
            teacherCode: true,
            qualification: true,
            specialization: true,
            biography: true,
          },
        },
        teacherAssignments: {
          where: {
            status: 'ACTIVE',
            course: { status: 'PUBLISHED' },
          },
          orderBy: { assignedAt: 'desc' },
          select: {
            assignmentRole: true,
            course: {
              select: {
                id: true,
                code: true,
                title: true,
                slug: true,
                shortDescription: true,
                thumbnailUrl: true,
                level: true,
                language: true,
                basePrice: true,
                currency: true,
                category: {
                  select: { id: true, name: true, slug: true },
                },
                _count: {
                  select: { enrollments: true, sections: true },
                },
              },
            },
          },
        },
      },
    });

    if (!teacher) {
      throw ApiError.notFound('Teacher profile not found.');
    }

    const totalStudentsTaught = teacher.teacherAssignments.reduce(
      (sum, a) => sum + a.course._count.enrollments,
      0
    );

    return {
      id: teacher.id,
      fullName: teacher.fullName,
      avatarUrl: teacher.avatarUrl,
      teacherCode: teacher.teacherProfile?.teacherCode || null,
      qualification: teacher.teacherProfile?.qualification || null,
      specialization: teacher.teacherProfile?.specialization || null,
      biography: teacher.teacherProfile?.biography || null,
      stats: {
        publishedCoursesCount: teacher.teacherAssignments.length,
        totalStudentsTaught,
      },
      courses: teacher.teacherAssignments.map((a) => ({
        id: a.course.id,
        code: a.course.code,
        title: a.course.title,
        slug: a.course.slug,
        shortDescription: a.course.shortDescription,
        thumbnailUrl: a.course.thumbnailUrl,
        level: a.course.level,
        language: a.course.language,
        basePrice: a.course.basePrice.toFixed(2),
        currency: a.course.currency,
        assignmentRole: a.assignmentRole,
        category: a.course.category,
        sectionCount: a.course._count.sections,
        enrolledStudentsCount: a.course._count.enrollments,
      })),
    };
  }

  /**
   * Lists public institute-wide GENERAL announcements whose publishAt <= now.
   */
  static async listPublicAnnouncements(query: Record<string, unknown>) {
    const page = parsePositiveInt(query.page, 1, 200);
    const limit = parsePositiveInt(query.limit, 10, 50);
    const skip = (page - 1) * limit;
    const now = new Date();

    const where: Prisma.AnnouncementWhereInput = {
      scope: 'GENERAL',
      publishAt: { lte: now },
    };

    const [total, rows] = await Promise.all([
      prisma.announcement.count({ where }),
      prisma.announcement.findMany({
        where,
        skip,
        take: limit,
        orderBy: { publishAt: 'desc' },
        select: {
          id: true,
          title: true,
          body: true,
          priority: true,
          publishAt: true,
        },
      }),
    ]);

    return {
      items: rows.map((a) => ({
        id: a.id,
        title: a.title,
        body: a.body,
        priority: a.priority,
        publishAt: a.publishAt.toISOString(),
      })),
      meta: buildPaginationMeta(page, limit, total),
    };
  }

  /**
   * Public preview of upcoming live classes across PUBLISHED courses
   * (strictly excludes room IDs, meeting providers, join tokens, and attendance codes).
   */
  static async listUpcomingLiveSchedule(query: Record<string, unknown>) {
    const limit = parsePositiveInt(query.limit, 10, 30);
    const courseFilter =
      typeof query.courseId === 'string' && query.courseId.trim().length > 0
        ? query.courseId.trim()
        : null;
    const now = new Date();

    const where: Prisma.LiveClassWhereInput = {
      status: { in: ['SCHEDULED', 'LIVE'] },
      scheduledEndAt: { gte: now },
      course: { status: 'PUBLISHED' },
    };

    if (courseFilter) {
      if (isUuid(courseFilter)) {
        where.courseId = courseFilter;
      } else {
        where.course = { status: 'PUBLISHED', slug: courseFilter };
      }
    }

    const classes = await prisma.liveClass.findMany({
      where,
      orderBy: { scheduledStartAt: 'asc' },
      take: limit,
      select: {
        id: true,
        title: true,
        description: true,
        batchLabel: true,
        scheduledStartAt: true,
        scheduledEndAt: true,
        status: true,
        course: {
          select: {
            id: true,
            code: true,
            title: true,
            slug: true,
          },
        },
        subject: {
          select: {
            id: true,
            name: true,
            code: true,
          },
        },
        teacher: {
          select: {
            id: true,
            fullName: true,
          },
        },
      },
    });

    return classes.map((lc) => ({
      id: lc.id,
      title: lc.title,
      description: lc.description,
      batchLabel: lc.batchLabel,
      scheduledStartAt: lc.scheduledStartAt.toISOString(),
      scheduledEndAt: lc.scheduledEndAt.toISOString(),
      status: lc.status,
      course: lc.course,
      subject: lc.subject,
      teacherName: lc.teacher.fullName,
    }));
  }
}

// ----------------------------------------------------------------------------
// CONTROLLER & ROUTER
// ----------------------------------------------------------------------------

function publicCacheControl(req: Request, res: Response, next: NextFunction) {
  if (req.path.startsWith('/certificates/verify')) {
    res.setHeader('Cache-Control', 'no-store');
  } else {
    res.setHeader('Cache-Control', 'public, max-age=60, stale-while-revalidate=120');
  }
  next();
}

export class PublicWebsiteController {
  static overview = catchAsync(async (_req: Request, res: Response) => {
    const data = await PublicWebsiteService.getOverview();
    return apiResponse(res, 200, 'Public institute overview retrieved successfully', data);
  });

  static categories = catchAsync(async (_req: Request, res: Response) => {
    const data = await PublicWebsiteService.listCategories();
    return apiResponse(res, 200, 'Public course categories retrieved successfully', data);
  });

  static courses = catchAsync(async (req: Request, res: Response) => {
    const result = await PublicWebsiteService.listCourses(
      req.query as Record<string, unknown>
    );
    return apiResponse(
      res,
      200,
      'Published courses retrieved successfully',
      result.items,
      result.meta
    );
  });

  static courseDetail = catchAsync(async (req: Request, res: Response) => {
    const data = await PublicWebsiteService.getCourseDetail(String(req.params.slugOrId));
    return apiResponse(res, 200, 'Public course details retrieved successfully', data);
  });

  static courseCurriculum = catchAsync(async (req: Request, res: Response) => {
    const data = await PublicWebsiteService.getCourseCurriculum(String(req.params.slugOrId));
    return apiResponse(res, 200, 'Public course curriculum retrieved successfully', data);
  });

  static coursePaymentMethods = catchAsync(async (req: Request, res: Response) => {
    const data = await PublicWebsiteService.getCoursePaymentMethods(
      String(req.params.slugOrId)
    );
    return apiResponse(
      res,
      200,
      'Public course payment plans and methods retrieved successfully',
      data
    );
  });

  static teachers = catchAsync(async (req: Request, res: Response) => {
    const result = await PublicWebsiteService.listTeachers(
      req.query as Record<string, unknown>
    );
    return apiResponse(
      res,
      200,
      'Public faculty directory retrieved successfully',
      result.items,
      result.meta
    );
  });

  static teacherProfile = catchAsync(async (req: Request, res: Response) => {
    const data = await PublicWebsiteService.getTeacherProfile(
      String(req.params.teacherIdOrCode)
    );
    return apiResponse(res, 200, 'Public teacher profile retrieved successfully', data);
  });

  static announcements = catchAsync(async (req: Request, res: Response) => {
    const result = await PublicWebsiteService.listPublicAnnouncements(
      req.query as Record<string, unknown>
    );
    return apiResponse(
      res,
      200,
      'Public announcements retrieved successfully',
      result.items,
      result.meta
    );
  });

  static liveSchedule = catchAsync(async (req: Request, res: Response) => {
    const data = await PublicWebsiteService.listUpcomingLiveSchedule(
      req.query as Record<string, unknown>
    );
    return apiResponse(res, 200, 'Upcoming public live schedule retrieved successfully', data);
  });

  static verifyCertificate = catchAsync(async (req: Request, res: Response) => {
    const data = await CertificatesService.verifyByCertificateNumber(
      String(req.params.certificateNumber)
    );
    return apiResponse(res, 200, 'Certificate verification lookup completed', data);
  });
}

export const publicRouter = Router();

// All routes under /api/v1/public are unauthenticated, read-only GET endpoints
publicRouter.use(publicCacheControl);

publicRouter.get('/overview', PublicWebsiteController.overview);
publicRouter.get('/categories', PublicWebsiteController.categories);
publicRouter.get('/courses', PublicWebsiteController.courses);
publicRouter.get('/courses/:slugOrId', PublicWebsiteController.courseDetail);
publicRouter.get('/courses/:slugOrId/curriculum', PublicWebsiteController.courseCurriculum);
publicRouter.get(
  '/courses/:slugOrId/payment-methods',
  PublicWebsiteController.coursePaymentMethods
);
publicRouter.get('/teachers', PublicWebsiteController.teachers);
publicRouter.get('/teachers/:teacherIdOrCode', PublicWebsiteController.teacherProfile);
publicRouter.get('/announcements', PublicWebsiteController.announcements);
publicRouter.get('/live-schedule', PublicWebsiteController.liveSchedule);
publicRouter.get(
  '/certificates/verify/:certificateNumber',
  PublicWebsiteController.verifyCertificate
);
