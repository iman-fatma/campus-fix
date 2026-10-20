# CampusFix — Student App (`campus_fix`)

> Paste this file at the start of a new AI chat. Last updated: 2026-10-20.
> Companion app: the Admin app (`campus_fix_admin`). Both use the SAME Firebase project.

## 0. How to work with the developer (read first)

- Developer: Iman, CS undergraduate, learning Flutter. Act as a sincere senior Flutter developer / teacher: explain WHY, share tools and tricks, teach good practice.
- Always give COMPLETE changed files (not snippets), pasted as text in the chat (no downloadable attachments), and say which OTHER files are needed or must change too.
- When something breaks, ask for the exact error text + file/line before guessing. Do not rewrite files you have not seen; ask the developer to paste them.
- Keep the student and admin apps in sync (see section 7).

## 1. What CampusFix is

Campus maintenance reporting for KFUEIT (Rahim Yar Khan, Pakistan). Students report campus issues (AC, electricity, water, Wi-Fi, furniture, cleaning, lab equipment, other) with a description, photo and GPS location. Admins see the reports in the admin app, assign staff, and update the status. Students see live status updates.

## 2. Tech stack

- Flutter (Dart 3 records are used; Flutter 3.27+ APIs such as `withValues`, `WidgetStateProperty`)
- State management + navigation + snackbars: **GetX** (`get`)
- Fonts: `google_fonts` (Inter, Poppins)
- Firebase: `firebase_auth`, `cloud_firestore`
- Images: `image_picker` -> uploaded to **Cloudinary** (unsigned preset) with `http`
- Location: `geolocator`; reverse geocoding via OpenStreetMap Nominatim with `http` (the `geocoding` package was dropped: `placemarkFromCoordinates` would not resolve)
- `url_launcher` (open Google Maps)
- IDE: Android Studio on Windows. Dart package name: `campus_fix`

## 3. Setup notes

- Firebase: `firebase_options.dart` present; Auth + Firestore enabled; rules in section 6 must be published.
- Cloudinary: `lib/services/cloudinary_service.dart` holds the cloud name and an UNSIGNED upload preset (already working: photos appear in the admin app). Never put the Cloudinary API secret in the app.
- Android `AndroidManifest.xml`: INTERNET, ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION, plus a `<queries>` VIEW/https intent for url_launcher (VERIFY all added).
- iOS `Info.plist`: location, camera, photo-library usage strings (VERIFY if iOS is used).

## 4. Folder structure (`lib/`)

Files marked ★ were written/reviewed in the latest work. "VERIFY" = not seen by the assistant.

```
lib/
├── main.dart                        Firebase init, GetMaterialApp (VERIFY)
├── firebase_options.dart
├── controllers/
│   ├── home_controller.dart         currentIndex, changePage(i), notificationCount (VERIFY: is count real or dummy?)
│   ├── reports_controller.dart ★    live stream of the signed-in student's complaints, counts, recent 3
│   ├── complaint_controller.dart ★  report form logic: photo, location, submit
│   └── (auth / profile controllers — VERIFY)
├── models/
│   ├── ticket_model.dart ★          SHARED with admin app, must stay byte-identical
│   └── (user model — VERIFY)
├── screens/
│   ├── home_screen.dart ★           MainNavigationContainer (bottom nav) + HomeScreen
│   ├── my_reports_screen.dart ★     live list of own reports
│   ├── report_complaint_screen.dart ★  the report form
│   ├── report_detail_screen.dart ★  read-only live detail of one report
│   ├── notifications_screen.dart    "Alerts" tab (VERIFY content)
│   ├── profile_screen.dart          (VERIFY)
│   ├── register_screen.dart         (VERIFY)
│   ├── complete_profile_screen.dart (VERIFY)
│   └── (login / verify-email screens — VERIFY)
├── services/
│   └── cloudinary_service.dart ★    uploadImage(File) -> secure_url
├── theme/
│   └── app_theme.dart               AppTheme colors (primaryNavy, textDark, textMuted, borderLight,
│                                    backgroundLight, openBg/openText, inProgressBg/Text,
│                                    assignedBg/Text, resolvedBg/Text)
├── utils/
│   └── ticket_ui.dart ★             TicketStatusStyle.of(status) + timeAgo(DateTime)
└── widgets/
    ├── widgets.dart                 provides CategoryGrid, CategoryTile, TicketCard, ActivityCard,
    │                                StatCard, SectionHeader, ProfileCard, ReportBanner,
    │                                AppLogoHeader, MaintenanceNotice (VERIFY barrel vs single file)
    └── category_picker_sheet.dart ★ bottom sheet reusing CategoryGrid
```

## 5. Features

### Done and working (tested by the developer unless noted)

Reporting flow
- Home -> Quick Report grid (8 tiles) OR "Report an issue" banner -> category picker sheet -> `ReportComplaintScreen(category)`.
- Form: title (min 5), description (min 15), building/room (required), priority chips (Low/Medium/High), optional photo (camera/gallery, resized to 1280px, quality 75), "Get current location" button (permission handling, GPS-off handling, Nominatim address, falls back to coordinates).
- Submit: uploads photo to Cloudinary, reads `students/{uid}` for name + reg no, writes the complaint through `TicketModel.newComplaintMap(...)`.
- Reg no is resolved in this order: students doc (several field names) -> Google display name pattern ("COSC231101093 name") -> the university email local part (`cosc231101070@kfueit.edu.pk`).
- `studentEmail` always comes from FirebaseAuth (verified), never from a text field.

Viewing reports
- `ReportsController` (GetX) keeps ONE Firestore listener (`complaints` where `studentId == uid`, sorted on device) and rebinds on login/logout via `authStateChanges`.
- Home: live Overview counts (Open = open/pending; In Progress = assigned + in progress; Resolved = resolved; Rejected not counted), Recent Activity = latest 3 reports (loading/empty/error states), tap opens detail.
- My Reports: live list, tap opens detail.
- Report detail: header (ticket no, status chip), progress timeline Open -> Assigned -> In Progress -> Resolved (Rejected shows a red banner), "Update from the admin team" (assignedTo + remarks), description + tappable photo (zoom), details (category, priority, location, address, submitted, last update), "View on Google Maps". Handles the report being deleted while open.

Auth/profile (from earlier conversations; code not reviewed recently, VERIFY each)
- Email/password registration restricted to the uni domain `@kfueit.edu.pk`, strong password rules, name availability check (`usernames` collection), Firebase verification email + waiting screen, profile completion, Google Sign-In restricted to the uni domain, `students/{uid}` with role `Student`.

### Not done / known issues / backlog

- [ ] Alerts tab and `notificationCount`: probably dummy; no push notifications (FCM) when an admin changes a status. (VERIFY)
- [ ] "View all" (Recent Activity) and "8 categories" in SectionHeader are not wired (SectionHeader may have no onTap; VERIFY).
- [ ] "Fall Semester 2024" in the Overview header is hardcoded and stale.
- [ ] `ReportBanner` has no `onTap`; it is wrapped in `GestureDetector + AbsorbPointer` as a stopgap (no ripple). Proper fix: add an onTap param to ReportBanner.
- [ ] Students cannot edit, cancel or delete a report; no feedback/rating after "Resolved".
- [ ] No pagination/limit on reports; no offline handling beyond Firestore cache.
- [ ] Only one photo per report.
- [ ] Admin `remarks` are visible to students ("Update from the admin team"). Decide: keep, or add a separate student-visible field.
- [ ] Login bug seen earlier (login accepting any password): status unknown, VERIFY.
- [ ] Architecture still mixed: `ReportComplaintScreen` is a StatefulWidget using `Get.put` in initState; Firestore calls live inside controllers (no repository layer); no named routes or Bindings; `ReportDetailScreen` keeps its own per-document listener (could read from ReportsController). `Get.put(ReportsController())` is called in `MainNavigationContainer.build` (a Binding would be cleaner). Where `HomeController` is registered: VERIFY.
- [ ] `geocoding` may still be in pubspec; it can be removed.
- [ ] Nominatim is fine for a semester project (User-Agent set, 8s timeout); not for production scale.
- [ ] Status/category strings are repeated in several places; move to shared constants.
- [ ] No automated tests.

## 6. Firestore data model and rules (project-wide, summarized)

Collections: `students/{uid}`, `admins/{uid}`, `adminRequests/{uid}` (old flow), `usernames/{key}`, `config/adminInvite` (secret, nobody can read from apps), `users` (legacy, admin only), `complaints/{id}`, `tickets` (legacy, ignored by both apps).

Helpers in rules: `isSignedIn()`, `isAdmin()` (verified email + doc in `admins/`), `hasUniEmail()` (`@kfueit.edu.pk`), `isUniUser()` (uni email + email_verified).

`complaints/{id}` document (written by the student app):

```
category        one of the 6 ADMIN categories (see section 7)
title           string 5..100
description     string 15..1000
locationDetail  string 1..100        (building/room)
priority        Low | Medium | High
imageUrl        null OR https://res.cloudinary.com/...
latitude        number -90..90
longitude       number -180..180
address         string <= 300
status          'Open'               (rules force this on create)
studentId       == request.auth.uid
studentName     string <= 100
studentEmail    must equal request.auth.token.email (case-insensitive)
regNo           string <= 30 (may be empty)
createdAt       == request.time      (FieldValue.serverTimestamp())
```

Rules for complaints:
- create: verified uni student with exactly those fields (`hasOnly`), OR any admin.
- read: admin, or the student who owns it (`studentId == uid`).
- update: admin only, and only keys `status, assignedTo, remarks, adminNote, updatedAt`; status in Open | Assigned | In Progress | Resolved | Rejected.
- delete: admin only.
- A temporary catch-all rule at the bottom covers every other collection for verified students/admins. EVERY collection that has its own rules MUST be listed in its exclusion list, because Firestore ORs matching rules (this already bit once).
- Known weak spot: `studentName` and `regNo` are client-supplied (email is verified by rules).

## 7. Cross-app contract (student <-> admin)

1. ONE `ticket_model.dart`, identical in both apps. Adding a complaint field means changing, in order: the model (both apps) -> `newComplaintMap` -> the `hasOnly([...])` list and checks in the rules -> the UI. Skipping the rules step gives "Missing or insufficient permissions". An old model copy gave "named parameter 'studentEmail' isn't defined".
2. Admin vocabulary is the standard.
    - Status: `Open, Assigned, In Progress, Resolved, Rejected`
    - Priority: `Low, Medium, High, Urgent` (students can only choose the first three)
    - Categories: `HVAC / Air Conditioning, Electrical & Lighting, Plumbing & Restroom, Furniture & Classroom, Network & WiFi, Other Facility Issue`
3. Student tile -> stored category (`TicketModel.categoryForTile`): AC & Fans -> HVAC / Air Conditioning; Electricity -> Electrical & Lighting; Water -> Plumbing & Restroom; Wi-Fi -> Network & WiFi; Furniture -> Furniture & Classroom; Cleaning, Lab Equip, Other -> Other Facility Issue.
4. Ticket number shown everywhere = stored `ticketNumber` or `#` + first 6 chars of the document id, uppercased.
5. Old complaints created before `studentEmail` existed show N/A for email; reg no is derived from the email when `regNo` is empty.

## 8. Architecture and conventions

- GetX controllers hold state and Firestore access; screens render with `Obx`; reusable UI lives in `widgets/`; shared helpers in `utils/`.
- Navigation: `Get.to(() => Screen())`; errors via `Get.snackbar`.
- Composite-index avoidance: `where('studentId')` without `orderBy`, sorted in Dart.
- Layout: responsive text scale clamp on Home, `ConstrainedBox(maxWidth: 640)`, `SafeArea`.

## 9. Manual test checklist

1. Log in; Home shows real counts and recent reports (or the empty box).
2. "Report an issue" opens the category sheet; any category opens the form.
3. Submit with and without photo; location button works; new report appears instantly.
4. In the admin app change status / assign / add remark; the student sees the progress line, counts and admin note update live.
5. Detail screen: photo zoom, map button, deleted-report message.