import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

const backendRoot = process.cwd();
const frontendRoot = path.resolve(backendRoot, '..', 'frontend');

test('Phase 18.1: Student audio unmuted, microphone permissions granted, and whiteboard/localrecording enabled', () => {
  const liveViews = fs.readFileSync(
    path.join(frontendRoot, 'src/features/live-learning/components/LiveClassesModernViews.tsx'),
    'utf8'
  );

  assert.ok(
    liveViews.includes('startWithAudioMuted: false'),
    'Students must not be force-muted on join'
  );
  assert.ok(
    liveViews.includes('startAudioMuted: 9999'),
    'Jitsi auto-mute threshold must be raised'
  );
  assert.ok(
    liveViews.includes('camera; microphone; fullscreen; display-capture; autoplay; clipboard-write'),
    'Jitsi iframe must explicitly allow microphone and camera'
  );
  assert.ok(
    liveViews.includes('whiteboard: {') && liveViews.includes('"whiteboard"'),
    'Jitsi Excalidraw whiteboard must be enabled and in toolbarButtons'
  );
  assert.ok(
    liveViews.includes('localRecording: {') && liveViews.includes('"localrecording"'),
    'Local browser recording must be enabled for teachers/admins'
  );
});

test('Phase 18.2: Blurred mobile video background disabled via DISABLE_VIDEO_BACKGROUND', () => {
  const liveViews = fs.readFileSync(
    path.join(frontendRoot, 'src/features/live-learning/components/LiveClassesModernViews.tsx'),
    'utf8'
  );

  assert.ok(
    liveViews.includes('DISABLE_VIDEO_BACKGROUND: true'),
    'Must disable Jitsi largeVideoBackground Gaussian blur canvas'
  );
});

test('Phase 18.3: Dedicated new-tab /live-room/[liveClassId] route and persistent sessionStartedAt timer', () => {
  const liveRoomPage = path.join(frontendRoot, 'src/app/live-room/[liveClassId]/page.tsx');
  assert.ok(fs.existsSync(liveRoomPage), 'Dedicated /live-room/[liveClassId] route must exist');

  const liveViews = fs.readFileSync(
    path.join(frontendRoot, 'src/features/live-learning/components/LiveClassesModernViews.tsx'),
    'utf8'
  );
  assert.ok(
    liveViews.includes('window.open(roomUrl, "_blank", "noopener")'),
    'Joining a live class must open dedicated classroom in a new tab'
  );
  assert.ok(
    liveViews.includes('ticket.sessionStartedAt') && liveViews.includes('onLeaveRef'),
    'Timer must anchor to sessionStartedAt and onLeave must use ref to prevent unmount on re-render'
  );

  const liveBackend = fs.readFileSync(
    path.join(backendRoot, 'src/modules/live-classes/live-classes.module.ts'),
    'utf8'
  );
  assert.ok(
    liveBackend.includes('sessionStartedAt:') && liveBackend.includes('serverNow:'),
    'Backend join ticket must return sessionStartedAt and serverNow'
  );
});

test('Phase 18.4: Attendance code auto-closes expired sessions, adds 30s grace, and resolves stale sessionId', () => {
  const attendanceBackend = fs.readFileSync(
    path.join(backendRoot, 'src/modules/attendance/attendance.module.ts'),
    'utf8'
  );
  assert.ok(
    attendanceBackend.includes('CLOCK_GRACE_MS = 30_000'),
    'Attendance submission must include 30s clock/network grace tolerance'
  );
  assert.ok(
    attendanceBackend.includes('activeCourseSessions') &&
      attendanceBackend.includes('remainingSeconds'),
    'Attendance module must resolve stale sessionIds to active matching session and return remainingSeconds'
  );

  const studentAttendance = fs.readFileSync(
    path.join(
      frontendRoot,
      'src/features/live-learning/components/LiveLearningAndAttendanceViews.tsx'
    ),
    'utf8'
  );
  assert.ok(
    studentAttendance.includes('s.status === "OPEN" && !s.isCodeExpired && !s.myRecord'),
    'StudentAttendanceView must exclude expired sessions from openSessions'
  );
});
