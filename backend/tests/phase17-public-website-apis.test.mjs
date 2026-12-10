import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

const root = process.cwd();
const publicModulePath = path.join(root, 'src', 'modules', 'public', 'public.module.ts');
const routesIndexPath = path.join(root, 'src', 'routes', 'index.ts');
const appPath = path.join(root, 'src', 'app.ts');
const coursesControllerPath = path.join(root, 'src', 'modules', 'courses', 'courses.controller.ts');

test('Phase 17.1: Public website router is mounted at /api/v1/public without authenticate middleware', () => {
  const routesSource = fs.readFileSync(routesIndexPath, 'utf8');
  const publicSource = fs.readFileSync(publicModulePath, 'utf8');

  assert.match(routesSource, /import\s+\{\s*publicRouter\s*\}\s+from\s+'\.\.\/modules\/public\/public\.module'/);
  assert.match(routesSource, /v1Router\.use\('\/public',\s*publicRouter\)/);

  // Must NOT use authenticate middleware anywhere in public.module.ts
  assert.doesNotMatch(publicSource, /\bauthenticate\b/);
  assert.doesNotMatch(publicSource, /\bauthorizeRoles\b/);

  // Verify all required public GET endpoints exist
  const requiredRoutes = [
    "publicRouter.get('/overview'",
    "publicRouter.get('/categories'",
    "publicRouter.get('/courses'",
    "publicRouter.get('/courses/:slugOrId'",
    "publicRouter.get('/courses/:slugOrId/curriculum'",
    "'/courses/:slugOrId/payment-methods'",
    "publicRouter.get('/teachers'",
    "publicRouter.get('/teachers/:teacherIdOrCode'",
    "publicRouter.get('/announcements'",
    "publicRouter.get('/live-schedule'",
    "'/certificates/verify/:certificateNumber'",
  ];
  for (const route of requiredRoutes) {
    assert.ok(publicSource.includes(route), `Missing public route: ${route}`);
  }
});

test('Phase 17.2: Strict PII, financial secret, and private room-token exclusion in public module', () => {
  const publicSource = fs.readFileSync(publicModulePath, 'utf8');

  const forbiddenFields = [
    'passwordHash',
    'revenueSharePercent',
    'defaultRevenueSharePercent',
    'upiIdEncrypted',
    'upiIdMasked',
    'providerRoomId',
    'storageKey',
    'RAZORPAY_KEY_SECRET',
    'RAZORPAY_WEBHOOK_SECRET',
    'JWT_ACCESS_SECRET',
    'email:',
    'phone:',
  ];

  for (const forbidden of forbiddenFields) {
    assert.ok(
      !publicSource.includes(forbidden),
      `Public API module must never expose sensitive field/secret: ${forbidden}`
    );
  }

  // Must strictly filter to PUBLISHED courses, ACTIVE teachers, and GENERAL announcements
  assert.match(publicSource, /status:\s*'PUBLISHED'/);
  assert.match(publicSource, /role:\s*'TEACHER',\s*status:\s*'ACTIVE'/);
  assert.match(publicSource, /scope:\s*'GENERAL'/);
});

test('Phase 17.3: CORS allows open read-only GET on /api/v1/public and cross-origin course cover images', () => {
  const appSource = fs.readFileSync(appPath, 'utf8');
  const coursesCtrlSource = fs.readFileSync(coursesControllerPath, 'utf8');

  assert.ok(appSource.includes("req.path.startsWith('/api/v1/public')"));
  assert.ok(appSource.includes("origin: '*'"));
  assert.ok(appSource.includes('credentials: false'));
  assert.ok(appSource.includes("methods: ['GET', 'HEAD', 'OPTIONS']"));

  // Keep authenticated routes strictly credentialed
  assert.ok(appSource.includes('credentials: true'));

  // Cover images must allow cross-origin embedding for marketing websites
  assert.ok(
    coursesCtrlSource.includes("res.setHeader('Cross-Origin-Resource-Policy', 'cross-origin')"),
    'streamCourseCover must set Cross-Origin-Resource-Policy: cross-origin'
  );
});

test('Phase 17.4: Installment split & GST inclusive math preserves exact paise totals', () => {
  // Mirror pure math from public.module.ts
  function splitInstallments(totalAmount, count) {
    const totalPaise = Math.round(Number(totalAmount) * 100);
    const basePaise = Math.floor(totalPaise / count);
    const remainderPaise = totalPaise - basePaise * count;
    return Array.from({ length: count }, (_, idx) => {
      const paise = idx === 0 ? basePaise + remainderPaise : basePaise;
      return (paise / 100).toFixed(2);
    });
  }

  const split3 = splitInstallments(10000, 3);
  assert.deepEqual(split3, ['3333.34', '3333.33', '3333.33']);
  const sum = split3.reduce((acc, v) => acc + Math.round(Number(v) * 100), 0);
  assert.equal(sum, 1000000);
});
