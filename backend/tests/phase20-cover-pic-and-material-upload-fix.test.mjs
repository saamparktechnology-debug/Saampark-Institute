import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

const backendRoot = path.resolve(process.cwd());
const frontendRoot = path.resolve(backendRoot, '..', 'frontend');

test('Phase 20.1: Course materials validation & service normalize categories to Prisma enum MaterialCategory (no 500 on NOTES)', () => {
  const validationSrc = fs.readFileSync(
    path.join(backendRoot, 'src', 'modules', 'materials', 'materials.validation.ts'),
    'utf8'
  );
  const serviceSrc = fs.readFileSync(
    path.join(backendRoot, 'src', 'modules', 'materials', 'materials.service.ts'),
    'utf8'
  );
  const controllerSrc = fs.readFileSync(
    path.join(backendRoot, 'src', 'modules', 'materials', 'materials.controller.ts'),
    'utf8'
  );

  assert.match(validationSrc, /export function normalizeMaterialCategory/);
  assert.match(validationSrc, /'STUDY_MATERIALS'/);
  assert.match(validationSrc, /NOTES:\s*'COURSE_NOTES'/);
  assert.match(serviceSrc, /normalizeMaterialCategory\(payload\.category\)/);
  assert.doesNotMatch(serviceSrc, /payload\.category \|\| 'NOTES'/);
  assert.match(controllerSrc, /Cross-Origin-Resource-Policy', 'cross-origin'/);
});

test('Phase 20.2: Course cover pictures are saved inside uploads/cover-pic/... and served via /api/v1/courses/cover-pic/:fileName', () => {
  const coursesServiceSrc = fs.readFileSync(
    path.join(backendRoot, 'src', 'modules', 'courses', 'courses.service.ts'),
    'utf8'
  );
  const coursesRouterSrc = fs.readFileSync(
    path.join(backendRoot, 'src', 'modules', 'courses', 'courses.router.ts'),
    'utf8'
  );
  const coursesValidationSrc = fs.readFileSync(
    path.join(backendRoot, 'src', 'modules', 'courses', 'courses.validation.ts'),
    'utf8'
  );

  assert.match(coursesServiceSrc, /const storageKey = `cover-pic\/\$\{finalName\}`/);
  assert.match(coursesServiceSrc, /return `\/api\/v1\/courses\/cover-pic\/\$\{encodeURIComponent\(finalName\)\}`/);
  assert.match(coursesServiceSrc, /readUploadedFileBuffer\(`cover-pic\/\$\{safeName\}`\)/);
  assert.match(coursesRouterSrc, /coursesRouter\.get\('\/cover-pic\/:fileName', CoursesController\.streamCourseCover\)/);
  assert.match(coursesValidationSrc, /\/api\/v1\/courses\/cover-pic\//);
});

test('Phase 20.3: Frontend CourseCoverImage uses NEXT_PUBLIC_API_BASE_URL and AdminCoursesView renders cover upload button on existing courses', () => {
  const coverComponentSrc = fs.readFileSync(
    path.join(frontendRoot, 'src', 'features', 'courses', 'components', 'CourseCoverImage.tsx'),
    'utf8'
  );
  const managementViewSrc = fs.readFileSync(
    path.join(frontendRoot, 'src', 'features', 'courses', 'components', 'CourseManagementViews.tsx'),
    'utf8'
  );

  assert.match(coverComponentSrc, /NEXT_PUBLIC_API_BASE_URL/);
  assert.match(coverComponentSrc, /setImgError\(false\)/);
  assert.match(managementViewSrc, /<CourseCoverImage/);
  assert.match(managementViewSrc, /<QuickChangeCoverButton/);
  assert.match(managementViewSrc, /updateCoverMutation\.mutate\(\{/);
});
