import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const backendRoot = path.resolve(__dirname, '..');
const repoRoot = path.resolve(backendRoot, '..');
const frontendRoot = path.resolve(repoRoot, 'frontend');

test('Phase 13-15.1: Additive Prisma Schema & MySQL Migration Integrity', () => {
  const schema = fs.readFileSync(path.join(backendRoot, 'prisma/schema.prisma'), 'utf8');
  const requiredModels = [
    'model Subject ',
    'model Chapter ',
    'model Topic ',
    'model QuestionBankItem ',
    'model LessonPlan ',
    'model AcademicDoubt ',
    'model AcademicDoubtMessage ',
    'model AiDoubtConversation ',
    'model AiDoubtMessage ',
    'model Announcement ',
  ];
  for (const m of requiredModels) {
    assert.ok(schema.includes(m), `schema.prisma must include ${m}`);
  }

  const migrationPath = path.join(
    backendRoot,
    'prisma/migrations/20261206120000_phase13_15_academic_ai_doubts_qbank_planner/migration.sql'
  );
  assert.ok(fs.existsSync(migrationPath), 'Additive migration.sql must exist');
  const sql = fs.readFileSync(migrationPath, 'utf8');
  assert.ok(
    !sql.toUpperCase().includes('DROP TABLE'),
    'Additive migration must never drop production tables'
  );
});

test('Phase 13-15.2: Backend Routers & Modules Mounted in v1Router', () => {
  const routesIndex = fs.readFileSync(path.join(backendRoot, 'src/routes/index.ts'), 'utf8');
  for (const mount of [
    "v1Router.use('/ai-doubts'",
    "v1Router.use('/master-data'",
    "v1Router.use('/doubts'",
    "v1Router.use('/question-bank'",
    "v1Router.use('/lesson-planner'",
  ]) {
    assert.ok(routesIndex.includes(mount), `routes/index.ts must mount ${mount}`);
  }

  const dashboardsRouter = fs.readFileSync(
    path.join(backendRoot, 'src/modules/dashboards/dashboards.router.ts'),
    'utf8'
  );
  assert.ok(
    dashboardsRouter.includes("'/student/performance'"),
    'dashboards.router.ts must expose /student/performance'
  );

  const materialsRouter = fs.readFileSync(
    path.join(backendRoot, 'src/modules/materials/materials.router.ts'),
    'utf8'
  );
  assert.ok(
    materialsRouter.includes("materialsRouter.get('/', MaterialsController.listAccessibleMaterials)"),
    'materials.router.ts must expose GET /api/v1/materials library'
  );

  const notifModule = fs.readFileSync(
    path.join(backendRoot, 'src/modules/notifications/notifications.module.ts'),
    'utf8'
  );
  assert.ok(
    notifModule.includes("'/announcements'") && notifModule.includes('dismissNotification'),
    'notifications.module.ts must implement announcements and dismiss'
  );
});

test('Phase 15: Custom-Domain Jitsi Meet JWT Auth & Nginx Reverse Proxy Configs', () => {
  const providers = fs.readFileSync(
    path.join(backendRoot, 'src/integrations/providers.adapter.ts'),
    'utf8'
  );
  assert.ok(
    providers.includes('JITSI_APP_ID') &&
      providers.includes('JITSI_JWT_ENABLED') &&
      providers.includes('jwtEnabled'),
    'JitsiVideoAdapter must support Prosody JWT signing and jwtEnabled flag'
  );

  const liveClassesMod = fs.readFileSync(
    path.join(backendRoot, 'src/modules/live-classes/live-classes.module.ts'),
    'utf8'
  );
  assert.ok(
    liveClassesMod.includes('jwtEnabled: jitsiTicket.jwtEnabled') &&
      liveClassesMod.includes('updateLiveClass') &&
      liveClassesMod.includes('cancelLiveClass'),
    'live-classes.module.ts must return jwtEnabled and support edit/cancel'
  );

  const modernLiveViews = fs.readFileSync(
    path.join(
      frontendRoot,
      'src/features/live-learning/components/LiveClassesModernViews.tsx'
    ),
    'utf8'
  );
  assert.ok(
    modernLiveViews.includes('jwt: ticket.token') &&
      modernLiveViews.includes('videoConferenceLeft') &&
      modernLiveViews.includes('readyToClose'),
    'Frontend Jitsi stage must pass jwt option and hook leave lifecycle events'
  );

  const jitsiNginx = fs.readFileSync(path.join(repoRoot, 'deploy/nginx-jitsi-meet.conf'), 'utf8');
  assert.ok(
    jitsiNginx.includes('meet.saampark.edu.in') &&
      jitsiNginx.includes('/external_api.js') &&
      jitsiNginx.includes('/xmpp-websocket'),
    'deploy/nginx-jitsi-meet.conf must configure meet.saampark.edu.in reverse proxy'
  );

  const lmsNginx = fs.readFileSync(path.join(repoRoot, 'deploy/nginx-argon-lms.conf'), 'utf8');
  assert.ok(
    lmsNginx.includes('Permissions-Policy') && lmsNginx.includes('frame-src'),
    'deploy/nginx-argon-lms.conf must include Permissions-Policy and frame-src CSP for Jitsi'
  );
});

test('Phase 13-16: Student & Teacher App Router Pages, Sidebar & Rebranding', () => {
  const requiredPages = [
    'src/app/student/(protected)/performance/page.tsx',
    'src/app/student/(protected)/ai-doubts/page.tsx',
    'src/app/student/(protected)/pdf-downloads/page.tsx',
    'src/app/student/(protected)/my-classes/page.tsx',
    'src/app/student/(protected)/notifications/page.tsx',
    'src/app/student/(protected)/calendar/page.tsx',
    'src/app/student/(protected)/doubts/page.tsx',
    'src/app/teacher/(protected)/doubts/page.tsx',
    'src/app/teacher/(protected)/question-bank/page.tsx',
    'src/app/teacher/(protected)/lesson-planner/page.tsx',
    'src/app/teacher/(protected)/master-data/page.tsx',
    'src/app/teacher/(protected)/notifications/page.tsx',
  ];
  for (const rel of requiredPages) {
    assert.ok(fs.existsSync(path.join(frontendRoot, rel)), `Missing Next.js page: ${rel}`);
  }

  const rootLayout = fs.readFileSync(path.join(frontendRoot, 'src/app/layout.tsx'), 'utf8');
  assert.ok(
    rootLayout.includes('Saampark Institute Private Limited') &&
      !rootLayout.includes('Gemini Argon'),
    'Root layout must be rebranded to Saampark Institute Private Limited'
  );

  assert.ok(
    !fs.existsSync(path.join(backendRoot, 'ACTIVE')) &&
      !fs.existsSync(path.join(frontendRoot, 'next.config.ts')) &&
      !fs.existsSync(path.join(frontendRoot, 'src/pages')),
    'Stray/duplicate files must be removed'
  );
});
