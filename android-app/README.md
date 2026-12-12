# Saampark Student Flutter App

## Included mobile screens (23)
1. Splash
2. Onboarding
3. Student Login
4. Student Registration
5. Student Dashboard
6. My Courses
7. Course Details
8. Study Materials
9. Assignments
10. Exams
11. Exam Results
12. Attendance
13. Calendar
14. Class Details
15. Notifications
16. Student Profile
17. Wallet
18. Payment History
19. Certificates
20. Referrals
21. Support
22. Support Ticket Details
23. Settings

## Implemented in this build
- Material 3 light and dark themes, with system/light/dark selection.
- Splash and onboarding navigation.
- Login request to the existing `POST /api/v1/auth/login` endpoint.
- Secure storage for the access token.
- Student dashboard with bottom navigation and links to all feature screens.
- Dedicated route and screen entry point for each of the 18 feature pages.
- Honest empty states instead of invented student/course/payment data.
- Sign-out clears the locally stored access token.

## Backend integration status
The mobile app is configured for the existing API at `http://127.0.0.1:4000/api/v1` when `adb reverse tcp:4000 tcp:4000` is active. The login endpoint is connected. The remaining feature pages are UI shells and do not fabricate API payloads. Their live data/actions must be connected only after the exact endpoint request/response contracts and access permissions are verified. Registration currently remains UI-only until its exact request contract is confirmed.

## Run locally
From the project root:

```powershell
flutter pub get
 dart format lib test
flutter analyze
flutter test
adb reverse tcp:4000 tcp:4000
flutter run -d 3C1653007L000000
```

This Flutter project is a separate mobile client. Website frontend, backend source, API routes, Prisma schema, migrations, and MySQL database are not included as modified project content.
