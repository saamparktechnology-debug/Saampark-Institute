# Saampark Institute — Public Website API Reference

Base URL (Production): `https://apiedu.saampark.com/api/v1/public`

All endpoints under `/api/v1/public/*` are:
- **Unauthenticated & Read-Only** (`GET` only, no Bearer token or cookies required)
- **CORS-Enabled** (`Access-Control-Allow-Origin: *` for public website domains such as `https://saampark.com`)
- **Zero-PII & Draft-Safe** (only `PUBLISHED` courses, `ACTIVE` teachers, `ACTIVE` categories, and `GENERAL` published announcements; never exposes emails, phones, revenue share, paid download keys, or Jitsi room tokens)
- **Cached** (`Cache-Control: public, max-age=60, stale-while-revalidate=120`; certificate verification uses `no-store`)

---

## Endpoints

| Method | Endpoint | Purpose |
| :--- | :--- | :--- |
| `GET` | `/api/v1/public/overview` | Institute info, live counts (courses, teachers, enrollments, certificates, upcoming classes), and supported payment methods |
| `GET` | `/api/v1/public/categories` | Active course categories with live published course counts |
| `GET` | `/api/v1/public/courses` | Paginated published courses catalog with search, filters, sorting, cover image, teachers, and payment plan summary |
| `GET` | `/api/v1/public/courses/:slugOrId` | Full public course detail page (description, curriculum, syllabus, teachers, payment plans + methods, upcoming live schedule preview) |
| `GET` | `/api/v1/public/courses/:slugOrId/curriculum` | Dedicated course curriculum (sections & lessons with preview flags) + academic syllabus (subjects → chapters → topics) |
| `GET` | `/api/v1/public/courses/:slugOrId/payment-methods` | Active payment plans (Full & Installment schedules with exact per-installment amounts), GST breakdown (SAC `999293`, 18%), and accepted payment methods |
| `GET` | `/api/v1/public/teachers` | Paginated public faculty directory with sanitized bio, qualification, specialization, and published courses taught |
| `GET` | `/api/v1/public/teachers/:teacherIdOrCode` | Individual public teacher profile (by UUID or `teacherCode`) + published courses taught |
| `GET` | `/api/v1/public/announcements` | Public institute-wide (`GENERAL`) notices and announcements (`publishAt <= now`) |
| `GET` | `/api/v1/public/live-schedule` | Upcoming live classes preview across published courses (titles, times, batch, subject, teacher — zero room IDs/tokens) |
| `GET` | `/api/v1/public/certificates/verify/:certificateNumber` | Public certificate authenticity verification (returns `ISSUED` / `REVOKED`, student name, course, issue date) |

---

## Query Parameters

### `GET /api/v1/public/courses`
- `category`: Category `slug` or `id`
- `level`: e.g. `BEGINNER`, `INTERMEDIATE`, `ADVANCED`
- `language`: e.g. `English`, `Hindi`, `Bengali`
- `search`: Matches course `title`, `code`, or `shortDescription`
- `hasInstallments`: `true` to filter courses offering installment plans
- `sort`: `newest` (default) | `price_asc` | `price_desc` | `popular` | `title_asc`
- `page`: Page number (default `1`)
- `limit`: Items per page (default `12`, max `50`)

### `GET /api/v1/public/teachers`
- `search`: Matches teacher name, specialization, or qualification
- `specialization`: Filter by specialization substring
- `page` (default `1`), `limit` (default `12`, max `50`)

### `GET /api/v1/public/announcements`
- `page` (default `1`), `limit` (default `10`, max `50`)

### `GET /api/v1/public/live-schedule`
- `courseId`: Optional course UUID or slug
- `limit`: Max upcoming classes (default `10`, max `30`)

---

## Course Cover Images
Course objects return `thumbnailUrl` (for example `/api/v1/courses/covers/<fileName>`). Prefix with your API origin (`https://apiedu.saampark.com`) to render directly in `<img src="..." />`. The endpoint sends `Cross-Origin-Resource-Policy: cross-origin` so images load cleanly on `https://saampark.com`.
