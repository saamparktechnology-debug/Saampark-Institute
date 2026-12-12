import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

const backendRoot = path.resolve(process.cwd());
const frontendRoot = path.resolve(backendRoot, '..', 'frontend');

const recordingsModulePath = path.join(
  backendRoot,
  'src',
  'modules',
  'recordings',
  'recordings.module.ts'
);
const recordingsModuleSrc = fs.readFileSync(recordingsModulePath, 'utf8');

test('Phase 19.1: Backend local recording storage saves to /backend/uploads/recordings with 500 MB streaming cap', () => {
  assert.match(recordingsModuleSrc, /export const MAX_RECORDING_SIZE_BYTES\s*=\s*500\s*\*\s*1024\s*\*\s*1024/);
  assert.match(recordingsModuleSrc, /export function getRecordingsUploadDir\(\)/);
  assert.match(recordingsModuleSrc, /path\.join\(baseDir,\s*['"]recordings['"]\)/);
  assert.match(recordingsModuleSrc, /req\.pipe\(writeStream\)/);
  assert.match(recordingsModuleSrc, /rec_\$\{crypto\.randomBytes\(8\)\.toString\(['"]hex['"]\)\}\$\{ext\}/);
  assert.match(recordingsModuleSrc, /provider:\s*['"]LOCAL_VPS['"]/);
});

test('Phase 19.2: Backend enforces full RBAC CRUD + Stream (206) + Admin/Teacher-only Download', () => {
  // Upload & Create routes
  assert.match(
    recordingsModuleSrc,
    /recordingsRouter\.post\(\s*['"]\/upload['"],\s*authorizeRoles\(['"]ADMIN['"],\s*['"]TEACHER['"]\)/
  );
  // Update & Delete routes
  assert.match(
    recordingsModuleSrc,
    /recordingsRouter\.patch\(\s*['"]\/:recordingId['"],\s*authorizeRoles\(['"]ADMIN['"],\s*['"]TEACHER['"]\)/
  );
  assert.match(
    recordingsModuleSrc,
    /recordingsRouter\.delete\(\s*['"]\/:recordingId['"],\s*authorizeRoles\(['"]ADMIN['"],\s*['"]TEACHER['"]\)/
  );
  // Stream supports 206 Partial Content
  assert.match(recordingsModuleSrc, /recordingsRouter\.get\(\s*['"]\/:recordingId\/stream['"]/);
  assert.match(recordingsModuleSrc, /res\.writeHead\(206,/);
  // Download strictly restricted to ADMIN and TEACHER (blocked for STUDENT)
  assert.match(
    recordingsModuleSrc,
    /recordingsRouter\.get\(\s*['"]\/:recordingId\/download['"],\s*authorizeRoles\(['"]ADMIN['"],\s*['"]TEACHER['"]\)/
  );
  assert.match(recordingsModuleSrc, /Content-Disposition/);
  assert.match(recordingsModuleSrc, /attachment; filename=/);
  // Delete removes physical file from disk for LOCAL_VPS recordings
  assert.match(recordingsModuleSrc, /fs\.unlinkSync\(fullPath\)/);
  // Preserves existing Phase 4/10 exports
  assert.match(recordingsModuleSrc, /export function extractAndValidateYouTubeVideoId/);
  assert.match(recordingsModuleSrc, /export function buildStudentWatermarkPayload/);
});

test('Phase 19.3: Frontend provides Admin & Teacher CRUD + Upload + Download + Admin route', () => {
  const adminPagePath = path.join(
    frontendRoot,
    'src',
    'app',
    'admin',
    '(protected)',
    'recorded-classes',
    'page.tsx'
  );
  assert.ok(fs.existsSync(adminPagePath), 'Admin recorded-classes page must exist');
  const adminPageSrc = fs.readFileSync(adminPagePath, 'utf8');
  assert.match(adminPageSrc, /<RoleRecordedClassesView role="ADMIN" \/>/);

  const navSrc = fs.readFileSync(
    path.join(frontendRoot, 'src', 'features', 'dashboards', 'dashboards.constant.ts'),
    'utf8'
  );
  assert.match(navSrc, /href:\s*['"]\/admin\/recorded-classes['"]/);

  const serviceSrc = fs.readFileSync(
    path.join(
      frontendRoot,
      'src',
      'features',
      'live-learning',
      'services',
      'live-learning.service.ts'
    ),
    'utf8'
  );
  assert.match(serviceSrc, /async uploadRecording\(/);
  assert.match(serviceSrc, /async updateRecording\(/);
  assert.match(serviceSrc, /async deleteRecording\(/);
  assert.match(serviceSrc, /getRecordingStreamUrl\(/);
  assert.match(serviceSrc, /getRecordingDownloadUrl\(/);

  const viewsSrc = fs.readFileSync(
    path.join(
      frontendRoot,
      'src',
      'features',
      'live-learning',
      'components',
      'LiveLearningAndAttendanceViews.tsx'
    ),
    'utf8'
  );
  assert.match(viewsSrc, /role:\s*"ADMIN"\s*\|\s*"TEACHER"\s*\|\s*"STUDENT"/);
  assert.match(viewsSrc, /const canManage = role === "ADMIN" \|\| role === "TEACHER"/);
  assert.match(viewsSrc, /controlsList=\{role === "STUDENT" \? "nodownload" : undefined\}/);
  assert.match(viewsSrc, /getRecordingDownloadUrl\(/);
  assert.match(viewsSrc, /handleDeleteRecording\(/);
  assert.match(viewsSrc, /handleSaveEdit/);

  const modernViewsSrc = fs.readFileSync(
    path.join(
      frontendRoot,
      'src',
      'features',
      'live-learning',
      'components',
      'LiveClassesModernViews.tsx'
    ),
    'utf8'
  );
  assert.match(modernViewsSrc, /role === "ADMIN"\s*\?\s*"\/admin\/recorded-classes"\s*:\s*"\/teacher\/recorded-classes"/);
});
