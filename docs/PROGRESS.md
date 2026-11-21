# Project Progress & Handoff

**Last updated:** 2026-11-21
**Resume with:** "Use the handoff skill and continue development."

## Status

| Phase | Modules | Status |
| :--- | :--- | :--- |
| Phase 1 | 1 KJV Reader, 2 Search/Sorting, 3 Local Smart Notes | **Done** (`flutter analyze` clean, Phase 1 unit & widget tests pass, verified on `emulator-5554` in Airplane Mode). |
| Phase 2 | 4 Connectivity & Auth Gate, 5 Auth (Firebase Email + Mock Email/SMS OTP `'123456'`), 6 Profile & Codes, 7 Share/Import Codes | **Done (Firebase Provisioned + Mock Toggleable)** — `flutter analyze` clean, **21/21** tests pass, debug APK builds (`build/app/outputs/flutter-apk/app-debug.apk`), cold launch + Auth Gate + Airplane Mode offline sheet verified on `emulator-5554`. Added `@` inline verse-mention autocomplete (`@exodu3:14`, `@1peter`) with colored inline links in Notes. End-to-end live email verification & two-account code sharing ready for user validation. |
| Phase 3 | 8 Friends, 9 Chat | Not started — needs `/plan` after Phase 2 live Firebase validation. |

## Key Decisions
- **Initial Backend Decision (Superseded for Live Mode): Supabase free tier** was originally implemented behind repository abstractions alongside `MockAuthRepository` (`'123456'`). Removed `supabase_flutter`, `supabase_auth_repository.dart`, `supabase/`, and `docs/SUPABASE_SETUP.md` once Firebase migration completed.
- **Updated Backend Decision (2026-11-21): Firebase Free Spark Plan** (`vitech0418@gmail.com` via `npx -y firebase-tools@latest` v15.37.0; project `kjv-bible-app-vitech` / number `1001729803691`, display name `"KJV Bible App"`).
- **Firestore Database Choice:** `(default)` Native / Standard Edition provisioned in `nam5` (100% free within Spark limits: 1 GiB, 50k reads / 20k writes daily).
- **Auth on Firebase Spark Free Tier:** Live Firebase mode (`BACKEND=firebase`, default in `AppConfig`) uses **Email + Password + Email Verification Link + Password Reset Link** (`FirebaseAuthRepository`, keeping `isAuthenticatedProvider == false` until `emailVerified` is true). `MockAuthRepository` (`'123456'` for both Email and SMS OTP) remains toggleable via `--dart-define=BACKEND=mock` and is auto-selected in headless widget tests via `isMockBackendProvider`.
- **PII & Rule 5 Isolation in `firestore.rules`:** Owner-only `users/{uid}` (stores email/phone PII) is separated from authenticated-readable `public_profiles/{uid}` (no PII); `users/{uid}/notes/{noteId}` is strictly owner-only; `shared_note_packs/{code}` enforces Rule 5 (`allow get` for any signed-in user knowing the exact code, `allow list` restricted to `ownerId == request.auth.uid || isPublic == true`).
- **Local DB:** `drift` + `sqlite3_flutter_libs` (`schemaVersion = 2` in `app_data.db`; bundled read-only `assets/db/kjv.db` with 66 books / 31,102 verses + FTS5).
- **State/Routing:** `flutter_riverpod` + `go_router` (`StatefulShellRoute` with Bible/Search/Notes/Social/Profile tabs; Auth Gate redirects gated routes to `/auth/login` with `intendedRoute`).
- **UI imports:** `package:material_ui/material_ui.dart` (required by Flutter 3.50.1; `flutter/material.dart` is deprecated).

## Completed (Phase 1 & Phase 2 Firebase Migration)
- **Phase 1:** `lib/core/database/` (`kjv_database.dart`, `app_database.dart` + `.g.dart`, `database_providers.dart`), `lib/core/verse_link/` (`verse_anchor.dart`, `reference_parser.dart`), `lib/core/theme/`, `lib/features/bible_reader|search|notes/`, `scripts/build_kjv_db.py`, `assets/db/kjv.db`.
- **Firebase Provisioning & Rules (`kjv-bible-app-vitech`):**
  - Registered Android app `1:1001729803691:android:3288abe900f83526c3beee` (`com.example.bible_app`) and downloaded `android/app/google-services.json`.
  - Created `.firebaserc`, `firebase.json` (Auth Email/Password + Firestore), and `firestore.indexes.json` (`shared_note_packs` composite indexes on `(ownerId ASC, createdAt DESC)` and `(ownerId ASC, isPublic ASC, createdAt DESC)`).
  - Enabled `firestore.googleapis.com` & Email/Password Auth, created `(default)` Standard Firestore (`nam5`), and deployed `firestore.rules` + `firestore.indexes.json`.
- **Phase 2 FlutterFire Codebase:**
  - Configured `com.google.gms.google-services` (`4.4.2`) in `android/settings.gradle.kts` & `android/app/build.gradle.kts`; generated `lib/firebase_options.dart`.
  - Replaced `supabase_flutter` with `firebase_core: ^5.2.0`, `firebase_auth: ^7.1.0`, `cloud_firestore: ^7.2.0` and removed Supabase files.
  - Implemented `FirebaseAuthRepository`, `FirebaseNotesRemoteRepository` (`users/{uid}/notes/{noteId}`), `FirebaseProfileRepository` (`users/{uid}` + PII-free `public_profiles/{uid}`), and `FirebaseShareCodeRepository` (`shared_note_packs/{code}`).
  - Updated `AppConfig` (`BACKEND=firebase` default, `BACKEND=mock` toggle), `auth_providers.dart` (`isMockBackendProvider`), `main.dart`, `LoginScreen`, `RegisterScreen`, `ForgotPasswordScreen`, `OtpVerificationScreen` (dual-mode OTP + Firebase email-link verification UI), `ProfileScreen`, and `docs/FIREBASE_SETUP.md`.
  - Added offline `@` inline Scripture mention autocomplete & auto-commit (`lib/core/verse_link/verse_mention_parser.dart`, `lib/features/notes/verse_link_text_controller.dart`) in `NoteEditorScreen` and `NotesScreen`: flexible spacing/casing (`@exodu3:14`, `@Exodus 3:14`, `@1`, `@1peter`), distinct blue inline link placeholders, automatic `VerseAnchor` attachment, cursor open-in-Reader action chip, and clickable Read/Preview mode.
- **Verification (2026-11-21):**
  - `flutter analyze`: **0 issues**.
  - `flutter test`: **21/21 passed** (`kjv_and_reference_test.dart`, `notes_database_test.dart`, `phase2_auth_and_gate_test.dart`, `phase2_sync_and_share_codes_test.dart`, `verse_mention_test.dart`, `widget_test.dart`).
  - `flutter build apk --debug`: succeeded (`build/app/outputs/flutter-apk/app-debug.apk`).
  - `emulator-5554`: installed debug APK, verified cold launch directly into KJV Reader (no login gate), verified online guest Profile tap triggers Sign In screen, and verified Airplane Mode cold launch + Profile tap shows non-blocking `"You are Offline"` sheet.

## Known Issues / Notes
- Android `applicationId` is still `com.example.bible_app`; set a real one (and re-register Android app in Firebase) before store release.
- System `java` on PATH is 1.8; Gradle build succeeded using Android Studio's JDK. `share_plus` emits a Kotlin Gradle Plugin warning in Flutter 3.50.1.
- Drift warning about `references(Notes, #id)` is harmless.
- Windows Developer Mode is off on this machine, so `flutter pub add/remove` warns about Windows plugin symlink support (Android APK build & `flutter test` succeed normally).
- `NoteEditorScreen` verse-link jump uses `popUntil(isFirst)` then `context.go('/bible')`.

## Next Steps
1. **User Live Emulator Validation (Phase 2 Checklist):**
   - Run live mode (`flutter run`, default `BACKEND=firebase`): create a guest note offline/online, tap Profile → Create Account with a real email, click the Firebase verification link in inbox, tap **I've Verified — Continue**, verify guest note syncs to `users/{uid}/notes` in Firestore, generate a `KJV-XXXX-XX` share code, toggle Public/Private, and import on Account B (then verify imported verse links open offline in Reader).
   - Optionally verify Mock OTP mode with `flutter run --dart-define=BACKEND=mock` (`123456`).
2. **`/plan` Phase 3 (Modules 8 & 9):**
   - Design and review Firestore schema, `firestore.rules` updates (delegating to `firestore-rules-author`), and composite indexes for **Module 8 (Friends System)** (`friendships`, `public_profiles` search without PII, friend Public code browser + one-tap import) and **Module 9 (Real-Time DM & Group Chat)** (`conversations`, `messages`, in-chat share code & `VerseAnchor` cards) plus `Mock*` local Drift equivalents.
3. **Implement & Verify Phase 3:** Build Modules 8 & 9, run `flutter analyze`, `flutter test`, `flutter build apk --debug`, and validate the Phase 3 two-account emulator checklist.
