export interface LiveClassItem {
  id: string;
  courseId: string;
  courseCode: string;
  courseTitle: string;
  subjectId?: string | null;
  subjectName?: string | null;
  batchLabel?: string | null;
  recordingEnabled?: boolean;
  teacherId: string;
  teacherName: string;
  teacherEmail: string;
  title: string;
  description: string | null;
  scheduledStartAt: string;
  scheduledEndAt: string;
  provider: string;
  providerRoomId: string | null;
  status: 'SCHEDULED' | 'LIVE' | 'ENDED' | 'CANCELLED';
  participantCount: number;
  createdAt: string;
}

export interface LiveRoomJoinTicket {
  liveClassId: string;
  courseId?: string;
  courseTitle: string;
  courseCode?: string;
  title: string;
  provider: 'JITSI_MEET' | 'YOUTUBE_LIVE' | 'HMS_100MS';
  providerRoomId: string;
  jitsiDomain?: string;
  jitsiRoomName?: string;
  embedUrl?: string;
  youtubeEmbedUrl?: string | null;
  roomRole: 'host' | 'co-host' | 'guest-student';
  participantDisplayName?: string;
  participantEmail?: string;
  token: string;
  jwtEnabled?: boolean;
  expiresAt: string;
  participantId: string;
  sessionStartedAt?: string;
  serverNow?: string;
}

export interface LiveClassParticipantItem {
  id: string;
  liveClassId: string;
  userId: string;
  fullName: string;
  email: string;
  participantRole: 'ADMIN' | 'STUDENT' | 'TEACHER' | 'SUPPORT';
  joinedAt: string;
  leftAt: string | null;
  durationSeconds: number;
}

export interface RecordingWatchProgressDto {
  lastPositionSeconds: number;
  watchedSeconds: number;
  completionPercent: number;
  completed: boolean;
  updatedAt: string;
}

export interface ClassRecordingItem {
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
  streamUrl?: string | null;
  downloadUrl?: string | null;
  fileSizeBytes?: number | null;
  canDownload?: boolean;
  durationSeconds: number;
  status: 'DRAFT' | 'REVIEW' | 'PUBLISHED' | 'ARCHIVED';
  publishedAt: string;
  createdAt: string;
  watermarkMeta?: {
    studentFullName: string;
    studentEmail: string;
    studentPhone: string;
    watermarkText: string;
  };
  myWatchProgress?: RecordingWatchProgressDto | null;
  watchAnalytics?: {
    uniqueViewersCount: number;
    completedViewersCount: number;
    averageCompletionPercent: number;
  };
}

export interface AttendanceRecordItem {
  id: string;
  studentId: string;
  studentName: string;
  studentEmail: string;
  status: 'PRESENT' | 'LATE' | 'ABSENT' | 'EXCUSED';
  markedAt: string;
  source: 'CODE' | 'MANUAL';
  correctedByName: string | null;
  correctionReason: string | null;
}

export interface AttendanceSessionItem {
  id: string;
  courseId: string;
  courseCode: string;
  courseTitle: string;
  minAttendancePercent: string;
  liveClassId: string | null;
  liveClassTitle: string | null;
  teacherName: string;
  sessionDate: string;
  startsAt: string;
  endsAt: string;
  codeExpiresAt: string;
  serverNow?: string;
  remainingSeconds?: number;
  isCodeExpired: boolean;
  status: 'OPEN' | 'CLOSED' | 'FINALIZED';
  myRecord: {
    id: string;
    status: 'PRESENT' | 'LATE' | 'ABSENT' | 'EXCUSED';
    markedAt: string;
    source: 'CODE' | 'MANUAL';
    correctionReason: string | null;
  } | null;
  records: AttendanceRecordItem[];
  enrolledRoster: Array<{
    id: string;
    fullName: string;
    email: string;
  }>;
}

export interface GeneratedAttendanceCodeResult {
  sessionId: string;
  courseId: string;
  courseCode: string;
  courseTitle: string;
  generatedCode: string;
  codeExpiresAt: string;
  expiryMinutes: number;
  status: 'OPEN' | 'CLOSED' | 'FINALIZED';
}

export interface LowAttendanceAlertDispatchResult {
  alertedStudentsCount: number;
  alertedStudents: Array<{
    studentId: string;
    studentName: string;
    studentEmail: string;
    courseCode: string;
    attendancePercent: number;
    minAttendancePercent: number;
    consecutiveClassesNeededToRecover: number;
  }>;
  dispatchedAt: string;
}
