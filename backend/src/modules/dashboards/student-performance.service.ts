import { Prisma } from '@prisma/client';
import { prisma } from '../../config/prisma';
import { AuthenticatedActor } from '../../types/express';

export interface StudentPerformanceAnalyticsDto {
  filters: {
    courseId: string | null;
    from: string | null;
    to: string | null;
  };
  kpis: {
    overallScorePercent: number;
    attendancePercent: number;
    assignmentCompletionPercent: number;
    examAveragePercent: number;
    coursesEnrolled: number;
    averageCourseProgressPercent: number;
    studyHoursLogged: number;
    pendingAssignmentsCount: number;
  };
  courseBreakdown: Array<{
    courseId: string;
    courseCode: string;
    courseTitle: string;
    enrollmentStatus: string;
    progressPercent: number;
    attendancePercent: number;
    assignmentScorePercent: number | null;
    examScorePercent: number | null;
    submittedAssignments: number;
    totalAssignments: number;
    examsTaken: number;
  }>;
  examTrend: Array<{
    attemptId: string;
    examId: string;
    examTitle: string;
    courseCode: string;
    score: number;
    totalMarks: number;
    percentage: number;
    passed: boolean;
    submittedAt: string;
  }>;
  assignmentBreakdown: Array<{
    assignmentId: string;
    title: string;
    courseCode: string;
    dueAt: string;
    maxMarks: number;
    status: string;
    marksAwarded: number | null;
    percentage: number | null;
  }>;
  attendanceSummary: {
    present: number;
    late: number;
    absent: number;
    excused: number;
    totalSessions: number;
    monthlyTrend: Array<{
      month: string;
      present: number;
      total: number;
      percentage: number;
    }>;
  };
  weakAreas: Array<{
    areaType: 'COURSE' | 'EXAM' | 'ATTENDANCE';
    label: string;
    courseCode: string;
    metricValue: number;
    threshold: number;
    recommendation: string;
  }>;
}

export class StudentPerformanceService {
  static async getStudentPerformance(
    actor: AuthenticatedActor,
    rawQuery: Record<string, unknown> = {}
  ): Promise<StudentPerformanceAnalyticsDto> {
    const courseIdFilter =
      typeof rawQuery.courseId === 'string' && rawQuery.courseId.trim()
        ? rawQuery.courseId.trim()
        : null;
    const fromDate =
      typeof rawQuery.from === 'string' && rawQuery.from.trim()
        ? new Date(rawQuery.from.trim())
        : null;
    const toDate =
      typeof rawQuery.to === 'string' && rawQuery.to.trim()
        ? new Date(rawQuery.to.trim())
        : null;

    const validFrom = fromDate && !Number.isNaN(fromDate.getTime()) ? fromDate : null;
    const validTo = toDate && !Number.isNaN(toDate.getTime()) ? toDate : null;

    const enrollmentWhere: Prisma.EnrollmentWhereInput = {
      studentId: actor.id,
      status: { in: ['ACTIVE', 'COMPLETED'] },
      ...(courseIdFilter ? { courseId: courseIdFilter } : {}),
    };

    const enrollments = await prisma.enrollment.findMany({
      where: enrollmentWhere,
      include: {
        course: { select: { id: true, code: true, title: true } },
      },
      orderBy: { enrolledAt: 'desc' },
    });

    const courseIds = enrollments.map((e) => e.courseId);

    const dateFilter = (field: string) => {
      if (!validFrom && !validTo) return {};
      const range: Record<string, Date> = {};
      if (validFrom) range.gte = validFrom;
      if (validTo) range.lte = validTo;
      return { [field]: range };
    };

    const [
      attendanceRecords,
      assignments,
      submissions,
      examAttempts,
      liveParticipations,
    ] = await Promise.all([
      prisma.attendanceRecord.findMany({
        where: {
          studentId: actor.id,
          ...(courseIds.length > 0
            ? { attendanceSession: { courseId: { in: courseIds } } }
            : { attendanceSession: { courseId: { in: [] } } }),
          ...dateFilter('markedAt'),
        },
        include: {
          attendanceSession: {
            select: { courseId: true, startsAt: true, course: { select: { code: true } } },
          },
        },
        orderBy: { markedAt: 'asc' },
      }),
      prisma.assignment.findMany({
        where: {
          courseId: { in: courseIds },
          ...dateFilter('dueAt'),
        },
        include: {
          course: { select: { code: true } },
        },
        orderBy: { dueAt: 'desc' },
      }),
      prisma.assignmentSubmission.findMany({
        where: {
          studentId: actor.id,
          assignment: { courseId: { in: courseIds } },
          ...dateFilter('submittedAt'),
        },
        include: {
          assignment: { select: { id: true, courseId: true, maxMarks: true } },
        },
      }),
      prisma.examAttempt.findMany({
        where: {
          studentId: actor.id,
          status: { in: ['SUBMITTED', 'EVALUATED'] },
          exam: { courseId: { in: courseIds } },
          ...dateFilter('submittedAt'),
        },
        include: {
          exam: {
            select: {
              id: true,
              courseId: true,
              title: true,
              totalMarks: true,
              passMarks: true,
              course: { select: { code: true } },
            },
          },
        },
        orderBy: { submittedAt: 'asc' },
      }),
      prisma.liveClassParticipant.findMany({
        where: {
          userId: actor.id,
          liveClass: { courseId: { in: courseIds } },
          ...dateFilter('joinedAt'),
        },
        select: { durationSeconds: true },
      }),
    ]);

    // Attendance KPIs & Monthly Trend
    let present = 0;
    let late = 0;
    let absent = 0;
    let excused = 0;
    const monthlyMap = new Map<string, { present: number; total: number }>();

    for (const rec of attendanceRecords) {
      if (rec.status === 'PRESENT') present++;
      else if (rec.status === 'LATE') late++;
      else if (rec.status === 'EXCUSED') excused++;
      else absent++;

      const d = rec.attendanceSession.startsAt;
      const monthKey = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
      const bucket = monthlyMap.get(monthKey) || { present: 0, total: 0 };
      bucket.total += 1;
      if (rec.status === 'PRESENT' || rec.status === 'LATE') {
        bucket.present += 1;
      }
      monthlyMap.set(monthKey, bucket);
    }

    const totalSessions = attendanceRecords.length;
    const attendancePercent =
      totalSessions > 0 ? Math.round(((present + late) / totalSessions) * 100) : 0;

    const monthlyTrend = Array.from(monthlyMap.entries())
      .sort(([a], [b]) => a.localeCompare(b))
      .map(([month, v]) => ({
        month,
        present: v.present,
        total: v.total,
        percentage: v.total > 0 ? Math.round((v.present / v.total) * 100) : 0,
      }));

    // Submissions indexed by assignmentId (latest attempt)
    const subByAssignment = new Map<string, (typeof submissions)[number]>();
    for (const sub of submissions) {
      const prev = subByAssignment.get(sub.assignmentId);
      if (!prev || sub.attemptNumber >= prev.attemptNumber) {
        subByAssignment.set(sub.assignmentId, sub);
      }
    }

    const assignmentBreakdown = assignments.map((a) => {
      const sub = subByAssignment.get(a.id);
      const maxMarks = Number(a.maxMarks);
      const marksAwarded = sub && sub.marksAwarded !== null ? Number(sub.marksAwarded) : null;
      const percentage =
        marksAwarded !== null && maxMarks > 0
          ? Math.round((marksAwarded / maxMarks) * 100)
          : null;
      return {
        assignmentId: a.id,
        title: a.title,
        courseCode: a.course.code,
        dueAt: a.dueAt.toISOString(),
        maxMarks,
        status: sub ? sub.status : 'PENDING',
        marksAwarded,
        percentage,
      };
    });

    const submittedCount = assignmentBreakdown.filter((a) => a.status !== 'PENDING').length;
    const pendingAssignmentsCount = assignmentBreakdown.filter((a) => a.status === 'PENDING').length;
    const assignmentCompletionPercent =
      assignments.length > 0 ? Math.round((submittedCount / assignments.length) * 100) : 0;

    const gradedAssignments = assignmentBreakdown.filter((a) => a.percentage !== null);
    const assignmentAvgPercent =
      gradedAssignments.length > 0
        ? Math.round(
            gradedAssignments.reduce((acc, item) => acc + (item.percentage || 0), 0) /
              gradedAssignments.length
          )
        : null;

    // Exam trend & average
    const examTrend = examAttempts.map((att) => {
      const score = att.score !== null ? Number(att.score) : 0;
      const totalMarks = Number(att.exam.totalMarks);
      const passMarks = Number(att.exam.passMarks);
      const percentage = totalMarks > 0 ? Math.round((score / totalMarks) * 100) : 0;
      return {
        attemptId: att.id,
        examId: att.examId,
        examTitle: att.exam.title,
        courseCode: att.exam.course.code,
        score,
        totalMarks,
        percentage,
        passed: score >= passMarks,
        submittedAt: (att.submittedAt || att.startedAt).toISOString(),
      };
    });

    const examAveragePercent =
      examTrend.length > 0
        ? Math.round(examTrend.reduce((acc, e) => acc + e.percentage, 0) / examTrend.length)
        : 0;

    // Study hours from live classes + exam attempts
    const totalLiveSeconds = liveParticipations.reduce(
      (sum, p) => sum + (p.durationSeconds || 0),
      0
    );
    const studyHoursLogged = Number((totalLiveSeconds / 3600).toFixed(1));

    // Average course progress
    const averageCourseProgressPercent =
      enrollments.length > 0
        ? Math.round(
            enrollments.reduce((acc, e) => acc + Number(e.progressPercent || 0), 0) /
              enrollments.length
          )
        : 0;

    // Overall score blends exam average and graded assignments (or progress if none yet)
    const scoreComponents: number[] = [];
    if (examTrend.length > 0) scoreComponents.push(examAveragePercent);
    if (assignmentAvgPercent !== null) scoreComponents.push(assignmentAvgPercent);
    const overallScorePercent =
      scoreComponents.length > 0
        ? Math.round(scoreComponents.reduce((a, b) => a + b, 0) / scoreComponents.length)
        : averageCourseProgressPercent;

    // Course breakdown
    const courseBreakdown = enrollments.map((e) => {
      const cAtt = attendanceRecords.filter((r) => r.attendanceSession.courseId === e.courseId);
      const cPresent = cAtt.filter((r) => r.status === 'PRESENT' || r.status === 'LATE').length;
      const cAttPct = cAtt.length > 0 ? Math.round((cPresent / cAtt.length) * 100) : 0;

      const cAssignments = assignments.filter((a) => a.courseId === e.courseId);
      const cSubmitted = cAssignments.filter((a) => subByAssignment.has(a.id));
      const cGraded = cSubmitted
        .map((a) => {
          const s = subByAssignment.get(a.id);
          const max = Number(a.maxMarks);
          return s && s.marksAwarded !== null && max > 0
            ? (Number(s.marksAwarded) / max) * 100
            : null;
        })
        .filter((v): v is number => v !== null);
      const cAssgnPct =
        cGraded.length > 0
          ? Math.round(cGraded.reduce((a, b) => a + b, 0) / cGraded.length)
          : null;

      const cExams = examAttempts.filter((att) => att.exam.courseId === e.courseId);
      const cExamPct =
        cExams.length > 0
          ? Math.round(
              cExams.reduce((acc, att) => {
                const max = Number(att.exam.totalMarks);
                const sc = att.score !== null ? Number(att.score) : 0;
                return acc + (max > 0 ? (sc / max) * 100 : 0);
              }, 0) / cExams.length
            )
          : null;

      return {
        courseId: e.courseId,
        courseCode: e.course.code,
        courseTitle: e.course.title,
        enrollmentStatus: e.status,
        progressPercent: Math.round(Number(e.progressPercent || 0)),
        attendancePercent: cAttPct,
        assignmentScorePercent: cAssgnPct,
        examScorePercent: cExamPct,
        submittedAssignments: cSubmitted.length,
        totalAssignments: cAssignments.length,
        examsTaken: cExams.length,
      };
    });

    // Weak areas derived strictly from real records
    const weakAreas: StudentPerformanceAnalyticsDto['weakAreas'] = [];
    for (const cb of courseBreakdown) {
      if (cb.examScorePercent !== null && cb.examScorePercent < 65) {
        weakAreas.push({
          areaType: 'COURSE',
          label: `${cb.courseTitle} — Exam Average`,
          courseCode: cb.courseCode,
          metricValue: cb.examScorePercent,
          threshold: 65,
          recommendation: 'Revise chapter notes and practice with AI Doubt Solver.',
        });
      }
      if (cb.attendancePercent > 0 && cb.attendancePercent < 75) {
        weakAreas.push({
          areaType: 'ATTENDANCE',
          label: `${cb.courseTitle} — Attendance`,
          courseCode: cb.courseCode,
          metricValue: cb.attendancePercent,
          threshold: 75,
          recommendation: 'Attend upcoming live sessions and review missed recordings.',
        });
      }
    }
    for (const ex of examTrend) {
      if (!ex.passed || ex.percentage < 60) {
        weakAreas.push({
          areaType: 'EXAM',
          label: ex.examTitle,
          courseCode: ex.courseCode,
          metricValue: ex.percentage,
          threshold: 60,
          recommendation: 'Review exam solutions and ask doubts in Teacher Doubt Queue.',
        });
      }
    }

    return {
      filters: {
        courseId: courseIdFilter,
        from: validFrom ? validFrom.toISOString() : null,
        to: validTo ? validTo.toISOString() : null,
      },
      kpis: {
        overallScorePercent,
        attendancePercent,
        assignmentCompletionPercent,
        examAveragePercent,
        coursesEnrolled: enrollments.length,
        averageCourseProgressPercent,
        studyHoursLogged,
        pendingAssignmentsCount,
      },
      courseBreakdown,
      examTrend,
      assignmentBreakdown,
      attendanceSummary: {
        present,
        late,
        absent,
        excused,
        totalSessions,
        monthlyTrend,
      },
      weakAreas: weakAreas.slice(0, 8),
    };
  }
}
