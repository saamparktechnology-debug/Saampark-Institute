import { apiClient } from '@/lib/axios';
import { ApiEnvelope } from '@/features/auth/types/auth.types';
import {
  AttendanceSessionItem,
  ClassRecordingItem,
  GeneratedAttendanceCodeResult,
  LiveClassItem,
  LiveClassParticipantItem,
  LiveRoomJoinTicket,
  LowAttendanceAlertDispatchResult,
  RecordingWatchProgressDto,
} from '../types/live-learning.types';

function getApiBaseUrl(): string {
  return (
    apiClient.defaults.baseURL ||
    process.env.NEXT_PUBLIC_API_BASE_URL ||
    'http://localhost:4000/api/v1'
  ).replace(/\/+$/, '');
}

export const liveLearningService = {
  async listLiveClasses(params?: Record<string, string | number>): Promise<LiveClassItem[]> {
    const res = await apiClient.get<ApiEnvelope<LiveClassItem[]>>('/live-classes', { params });
    return res.data.data;
  },

  async createLiveClass(payload: {
    courseId: string;
    subjectId?: string | null;
    teacherId?: string;
    title: string;
    description?: string;
    batchLabel?: string | null;
    recordingEnabled?: boolean;
    scheduledStartAt: string;
    scheduledEndAt: string;
    provider?: 'JITSI_MEET' | 'YOUTUBE_LIVE' | 'HMS_100MS';
    youtubeLiveUrlOrId?: string | null;
  }): Promise<LiveClassItem> {
    const res = await apiClient.post<ApiEnvelope<LiveClassItem>>('/live-classes', payload);
    return res.data.data;
  },

  async updateLiveClass(
    liveClassId: string,
    payload: {
      title?: string;
      description?: string | null;
      subjectId?: string | null;
      batchLabel?: string | null;
      recordingEnabled?: boolean;
      scheduledStartAt?: string;
      scheduledEndAt?: string;
      provider?: 'JITSI_MEET' | 'YOUTUBE_LIVE' | 'HMS_100MS';
      youtubeLiveUrlOrId?: string | null;
    }
  ): Promise<LiveClassItem> {
    const res = await apiClient.patch<ApiEnvelope<LiveClassItem>>(
      `/live-classes/${liveClassId}`,
      payload
    );
    return res.data.data;
  },

  async cancelLiveClass(liveClassId: string): Promise<LiveClassItem> {
    const res = await apiClient.delete<ApiEnvelope<LiveClassItem>>(
      `/live-classes/${liveClassId}`
    );
    return res.data.data;
  },

  async updateLiveClassStatus(
    liveClassId: string,
    status: 'SCHEDULED' | 'LIVE' | 'ENDED' | 'CANCELLED'
  ): Promise<LiveClassItem> {
    const res = await apiClient.patch<ApiEnvelope<LiveClassItem>>(
      `/live-classes/${liveClassId}/status`,
      { status }
    );
    return res.data.data;
  },

  async issueJoinToken(liveClassId: string): Promise<LiveRoomJoinTicket> {
    const res = await apiClient.post<ApiEnvelope<LiveRoomJoinTicket>>(
      `/live-classes/${liveClassId}/join-token`
    );
    return res.data.data;
  },

  async leaveLiveClass(liveClassId: string): Promise<{
    participantId: string;
    liveClassId: string;
    joinedAt: string;
    leftAt: string;
    durationSeconds: number;
  }> {
    const res = await apiClient.post<
      ApiEnvelope<{
        participantId: string;
        liveClassId: string;
        joinedAt: string;
        leftAt: string;
        durationSeconds: number;
      }>
    >(`/live-classes/${liveClassId}/leave`);
    return res.data.data;
  },

  async listParticipants(liveClassId: string): Promise<LiveClassParticipantItem[]> {
    const res = await apiClient.get<ApiEnvelope<LiveClassParticipantItem[]>>(
      `/live-classes/${liveClassId}/participants`
    );
    return res.data.data;
  },

  async listRecordings(params?: Record<string, string | number>): Promise<ClassRecordingItem[]> {
    const res = await apiClient.get<ApiEnvelope<ClassRecordingItem[]>>('/recordings', { params });
    return res.data.data;
  },

  async createRecording(payload: {
    courseId: string;
    liveClassId?: string | null;
    title: string;
    youtubeUrlOrId: string;
    durationSeconds: number;
    status: 'DRAFT' | 'PUBLISHED' | 'ARCHIVED';
  }): Promise<ClassRecordingItem> {
    const res = await apiClient.post<ApiEnvelope<ClassRecordingItem>>('/recordings', payload);
    return res.data.data;
  },

  async uploadRecording(
    file: File,
    meta: {
      courseId: string;
      liveClassId?: string | null;
      title: string;
      durationSeconds?: number;
      status?: 'DRAFT' | 'PUBLISHED' | 'ARCHIVED';
    },
    onProgress?: (percent: number) => void
  ): Promise<ClassRecordingItem> {
    const params = new URLSearchParams({
      courseId: meta.courseId,
      title: meta.title,
      durationSeconds: String(Math.max(0, Math.floor(meta.durationSeconds ?? 0))),
      status: meta.status || 'PUBLISHED',
      fileName: file.name,
    });
    if (meta.liveClassId) {
      params.set('liveClassId', meta.liveClassId);
    }

    const url = `${getApiBaseUrl()}/recordings/upload?${params.toString()}`;

    return new Promise<ClassRecordingItem>((resolve, reject) => {
      const xhr = new XMLHttpRequest();
      xhr.open('POST', url, true);
      xhr.withCredentials = true;
      xhr.setRequestHeader('Content-Type', file.type || 'video/webm');

      xhr.upload.onprogress = (event) => {
        if (event.lengthComputable && onProgress) {
          const pct = Math.min(100, Math.round((event.loaded / event.total) * 100));
          onProgress(pct);
        }
      };

      xhr.onload = () => {
        try {
          const parsed = JSON.parse(xhr.responseText || '{}') as ApiEnvelope<ClassRecordingItem> & {
            message?: string;
          };
          if (xhr.status >= 200 && xhr.status < 300 && parsed.data) {
            onProgress?.(100);
            resolve(parsed.data);
          } else {
            reject(
              new Error(parsed.message || `Upload failed with HTTP status ${xhr.status}`)
            );
          }
        } catch {
          reject(new Error(`Upload failed with HTTP status ${xhr.status}`));
        }
      };

      xhr.onerror = () => {
        reject(new Error('Network error while uploading recording. Please try again.'));
      };

      xhr.send(file);
    });
  },

  async updateRecording(
    recordingId: string,
    payload: {
      title?: string;
      liveClassId?: string | null;
      durationSeconds?: number;
      status?: 'DRAFT' | 'PUBLISHED' | 'ARCHIVED';
      youtubeUrlOrId?: string;
    }
  ): Promise<ClassRecordingItem> {
    const res = await apiClient.patch<ApiEnvelope<ClassRecordingItem>>(
      `/recordings/${recordingId}`,
      payload
    );
    return res.data.data;
  },

  async updateRecordingStatus(
    recordingId: string,
    status: 'DRAFT' | 'PUBLISHED' | 'ARCHIVED'
  ): Promise<ClassRecordingItem> {
    const res = await apiClient.patch<ApiEnvelope<ClassRecordingItem>>(
      `/recordings/${recordingId}/status`,
      { status }
    );
    return res.data.data;
  },

  async deleteRecording(recordingId: string): Promise<{
    id: string;
    deletedFile: boolean;
  }> {
    const res = await apiClient.delete<
      ApiEnvelope<{
        id: string;
        deletedFile: boolean;
      }>
    >(`/recordings/${recordingId}`);
    return res.data.data;
  },

  getRecordingStreamUrl(recordingId: string): string {
    return `${getApiBaseUrl()}/recordings/${recordingId}/stream`;
  },

  getRecordingDownloadUrl(recordingId: string): string {
    return `${getApiBaseUrl()}/recordings/${recordingId}/download`;
  },

  async saveWatchProgress(
    recordingId: string,
    payload: {
      lastPositionSeconds: number;
      watchedSeconds: number;
      completed?: boolean;
    }
  ): Promise<RecordingWatchProgressDto> {
    const res = await apiClient.post<ApiEnvelope<RecordingWatchProgressDto>>(
      `/recordings/${recordingId}/progress`,
      payload
    );
    return res.data.data;
  },

  async listAttendanceSessions(
    params?: Record<string, string | number>
  ): Promise<AttendanceSessionItem[]> {
    const res = await apiClient.get<ApiEnvelope<AttendanceSessionItem[]>>('/attendance/sessions', {
      params,
    });
    return res.data.data;
  },

  async generateSessionCode(payload: {
    courseId: string;
    liveClassId?: string | null;
    expiryMinutes: number;
  }): Promise<GeneratedAttendanceCodeResult> {
    const res = await apiClient.post<ApiEnvelope<GeneratedAttendanceCodeResult>>(
      '/attendance/sessions',
      payload
    );
    return res.data.data;
  },

  async submitAttendanceCode(
    sessionId: string,
    code: string
  ): Promise<{
    recordId: string;
    attendanceSessionId: string;
    courseTitle: string;
    status: string;
    source: string;
    markedAt: string;
  }> {
    const res = await apiClient.post<
      ApiEnvelope<{
        recordId: string;
        attendanceSessionId: string;
        courseTitle: string;
        status: string;
        source: string;
        markedAt: string;
      }>
    >(`/attendance/sessions/${sessionId}/submit-code`, { code });
    return res.data.data;
  },

  async manualOverrideAttendance(
    sessionId: string,
    payload: {
      studentId: string;
      status: 'PRESENT' | 'LATE' | 'ABSENT' | 'EXCUSED';
      correctionReason: string;
    }
  ) {
    const res = await apiClient.patch<ApiEnvelope<unknown>>(
      `/attendance/sessions/${sessionId}/override`,
      payload
    );
    return res.data.data;
  },

  async updateAttendanceSessionStatus(
    sessionId: string,
    status: 'OPEN' | 'CLOSED' | 'FINALIZED'
  ) {
    const res = await apiClient.patch<ApiEnvelope<unknown>>(
      `/attendance/sessions/${sessionId}/status`,
      { status }
    );
    return res.data.data;
  },

  async dispatchLowAttendanceAlerts(payload?: {
    courseId?: string;
  }): Promise<LowAttendanceAlertDispatchResult> {
    const res = await apiClient.post<ApiEnvelope<LowAttendanceAlertDispatchResult>>(
      '/attendance/low-attendance-alerts',
      payload || {}
    );
    return res.data.data;
  },
};
