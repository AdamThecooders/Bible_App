# Project Progress & Handoff

**Last updated:** 2026-11-21
**Resume with:** "Use the handoff skill and continue development."

## Status

| Phase | Modules | Status |
| :--- | :--- | :--- |
| Phase 1 | 1 KJV Reader, 2 Search/Sorting, 3 Local Smart Notes | **Done** (analyze clean, 6/6 Phase 1 tests, debug APK builds). Emulator checklist pending user validation. |
| Phase 2 | 4 Connectivity & Auth Gate, 5 Auth (Email OTP + SMS mock), 6 Profile & Codes, 7 Share/Import Codes | **Done (Mock-First + Supabase-Ready)** — analyze clean, 14/14 tests pass, debug APK builds. Live Supabase account & two-emulator test deferred until user provides credentials. |
| Phase 3 | 8 Friends, 9 Chat | Not started — needs `/plan` |

## Key Decisions
- **Backend (Phase 2/3): Supabase free tier** instead of Firebase (Firebase Spark blocks SMS OTP and caps email links at 5/day). Postgres RLS enforces Public/Private codes.
- **Mock-First Mode (`BACKEND=mock`, default):** Full Phase 2 runs locally via persistent Drift tables (`MockCloudNotes`, `MockSharedPacks`, `MockProfiles`) and `MockAuthRepository` (OTP `'123456'`). Live Supabase activates via `--dart-define=BACKEND=supabase --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`.
- **Email OTP live and free** via Supabase Auth + custom SMTP (Brevo 300/day recommended; `docs/SUPABASE_SETUP.md`). **SMS OTP works in mock mode (`'123456'`) and is disabled in live mode** until a paid SMS gateway is configured.
- **Login method:** Email/Phone + Password for Login; 6-digit OTP for Register and Forgot Password.
- **Local DB:** `drift` + `sqlite3_flutter_libs` (`schemaVersion = 2` in `app_data.db`; bundled read-only `assets/db/kjv.db` with 66 books / 31,102 verses + FTS5).
- **State/Routing:** `flutter_riverpod` + `go_router` (`StatefulShellRoute` with Bible/Search/Notes/Social/Profile tabs; Auth Gate redirects gated routes to `/auth/login` with `intendedRoute`).
- **UI imports:** `package:material_ui/material_ui.dart` (required by Flutter 3.50.1; `flutter/material.dart` is deprecated).

## Phase 1 Implemented
- `lib/core/database/`: `kjv_database.dart`, `app_database.dart` (+ `.g.dart`), `database_providers.dart`
- `lib/core/verse_link/`: `verse_anchor.dart`, `reference_parser.dart`
- `lib/core/routing/app_router.dart`, `lib/core/theme/`
- `lib/features/bible_reader|search|notes/`
- Tests: `test/kjv_and_reference_test.dart`, `notes_database_test.dart`

## Phase 2 Implemented
- **Config & Permissions:** `lib/core/config/app_config.dart`, `android/app/src/main/AndroidManifest.xml` (`INTERNET`, `ACCESS_NETWORK_STATE`), `pubspec.yaml` (`connectivity_plus`, `flutter_secure_storage`, `supabase_flutter`, `share_plus`).
- **Module 4 (Connectivity & Auth Gate):** `lib/core/connectivity/connectivity_provider.dart`, `connectivity_banner.dart`, `lib/core/routing/auth_gate.dart`, updated `app_router.dart` & `main.dart`.
- **Module 5 (Auth & Dual-Channel OTP):** `lib/features/auth/` (`auth_models.dart`, `auth_repository.dart`, `secure_session_store.dart`, `mock_auth_repository.dart`, `supabase_auth_repository.dart`, `auth_providers.dart`, `login_screen.dart`, `register_screen.dart`, `otp_verification_screen.dart`, `forgot_password_screen.dart`).
- **Notes Cloud Sync:** `lib/features/notes/sync/` (`notes_remote_repository.dart`, `sync_service.dart`), `AppDatabase` v2 (`markNotesSynced`, `upsertNoteFromRemote`, `importSharedPackNotes`, `MockCloudNotes`, `MockSharedPacks`, `MockProfiles`).
- **Module 6 & 7 (Profile, Note Codes & Share/Import):** `lib/features/profile/` (`profile_repository.dart`, `profile_screen.dart`), `lib/features/share_codes/` (`share_code_models.dart`, `share_code_repository.dart`, `share_notes_screen.dart`, `import_code_screen.dart`, `social_hub_screen.dart`), updated `notes_screen.dart` & `notes_controller.dart`.
- **Supabase Migration & Setup Docs:** `supabase/migrations/0001_phase2.sql` (RLS + `import_pack` RPC + `handle_new_user` trigger), `docs/SUPABASE_SETUP.md`.
- **Tests:** `test/phase2_auth_and_gate_test.dart`, `test/phase2_sync_and_share_codes_test.dart`, expanded `test/widget_test.dart` (14/14 passing).

## Known Issues / Notes
- Android `applicationId` is still `com.example.bible_app`; set a real one before release.
- System `java` on PATH is 1.8; Gradle build succeeded using Android Studio's JDK (emits harmless `source/target value 8` warning from a plugin). `share_plus` also emits a Kotlin Gradle Plugin warning in Flutter 3.50.1.
- Drift warning about `references(Notes, #id)` is harmless.
- `NoteEditorScreen` verse-link jump uses `popUntil(isFirst)` then `context.go('/bible')`.
- Live Supabase Email OTP & two-account cross-device code import remain untested against a real project until user supplies Supabase credentials (`docs/SUPABASE_SETUP.md`).

## Next Steps
1. User validates Phase 1 + Phase 2 Android Emulator checklist in mock mode (Airplane Mode offline banner/sheets, online Guest → Register OTP `'123456'` → guest note migration → Generate & Import `KJV-XXXX-XX` code → go Offline & tap imported verse link).
2. Optional when ready: User creates free Supabase + Brevo accounts per `docs/SUPABASE_SETUP.md`, applies `supabase/migrations/0001_phase2.sql`, and tests live mode with `--dart-define`.
3. `/plan` Phase 3: Module 8 (Friends System: discovery, requests, friend profile viewing Public codes only) and Module 9 (Real-Time 1-on-1 DM & Group Chat via Supabase Realtime + mock counterparts).
