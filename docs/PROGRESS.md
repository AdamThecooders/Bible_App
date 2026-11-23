# Project Progress & Handoff

**Last updated:** 2026-11-22
**Resume with:** "Use the handoff skill and continue development."

## Status

| Phase | Modules | Status |
| :--- | :--- | :--- |
| Phase 1 | 1 KJV Reader, 2 Search/Sorting, 3 Local Smart Notes | **Done** (`flutter analyze` clean, Phase 1 unit & widget tests pass, verified on `emulator-5554` in Airplane Mode). |
| Phase 2 | 4 Connectivity & Auth Gate, 5 Auth (Firebase Email + Mock Email/SMS OTP `'123456'`), 6 Profile & Codes, 7 Share/Import Codes | **Done (Firebase Provisioned + Mock Toggleable)** — `flutter analyze` clean, all Phase 2 tests pass, cold launch + Auth Gate + Airplane Mode offline sheet verified on `emulator-5554`. Added `@` inline verse-mention autocomplete (`@exodu3:14`, `@1peter`) with colored inline links in Notes. |
| Phase 3 | 8 Friends System, 9 Real-Time Chat (DM & Group Chat) | **Done (Firebase Rules/Indexes Deployed + Mock Parity)** — `flutter analyze` clean (0 issues), **28/28** tests pass, debug APK built & installed on `emulator-5554`. Ready for two-/three-account live Firebase emulator validation. |

## Key Decisions
- **Initial Backend Decision (Superseded for Live Mode): Supabase free tier** was originally implemented behind repository abstractions alongside `MockAuthRepository` (`'123456'`). Removed `supabase_flutter`, `supabase_auth_repository.dart`, `supabase/`, and `docs/SUPABASE_SETUP.md` once Firebase migration completed.
- **Updated Backend Decision (2026-11-21): Firebase Free Spark Plan** (`vitech0418@gmail.com` via `npx -y firebase-tools@latest` v15.37.0; project `kjv-bible-app-vitech` / number `1001729803691`, display name `"KJV Bible App"`).
- **Firestore Database Choice:** `(default)` Native / Standard Edition provisioned in `nam5` (100% free within Spark limits: 1 GiB, 50k reads / 20k writes daily).
- **Auth on Firebase Spark Free Tier:** Live Firebase mode (`BACKEND=firebase`, default in `AppConfig`) uses **Email + Password** (`FirebaseAuthRepository`) with direct registration/login (email-verification-link blocking temporarily disabled per user request so new accounts enter Online mode immediately; Password Reset Link remains active). `MockAuthRepository` (`'123456'` for both Email and SMS OTP) remains toggleable via `--dart-define=BACKEND=mock` and is auto-selected in headless widget tests via `isMockBackendProvider`. Pre-verified test accounts (`reader1@kjvapp.test`, `reader2@kjvapp.test`, `wealthadam23@gmail.com`, password `Password123!`) are provisioned in `kjv-bible-app-vitech`.
- **PII & Rule 5 Isolation in `firestore.rules`:** Owner-only `users/{uid}` (stores email/phone PII) is separated from authenticated-readable `public_profiles/{uid}` (no PII); `users/{uid}/notes/{noteId}` is strictly owner-only; `shared_note_packs/{code}` enforces Rule 5 (`allow get` for any signed-in user knowing the exact code, `allow list` restricted to `ownerId == request.auth.uid || isPublic == true`).
- **Inline `@` Verse Mention Links (2026-11-21):** Typing `@` + letter/number in Smart Notes (`NoteEditorScreen`) offers offline autocomplete from `KjvDatabase` with flexible spacing/casing (`@exodu3:14`, `@Exodus 3:14`, `@1`, `@1peter`), auto-commits completed mentions into clean canonical placeholder text styled in distinct link blue (`#1565C0` light / `#64B5F6` dark) via `VerseLinkTextEditingController` and `VerseLinkRichText`, and automatically attaches the structured `VerseAnchor` to `NoteVerseAnchors` so Rule 4 holds across offline reading, Firestore sync, and Share Code imports.
- **Phase 3 Social & Real-Time Chat Architecture (2026-11-21):**
  - **Privacy-Preserving Discovery:** Added `displayNameLower` to `public_profiles/{uid}` (non-PII prefix search) and a non-listable `email_lookups/{sha256Email}` collection (`allow get: if isAuthenticated(); allow list: if false;`, using `crypto: ^3.0.6`) so friends can be found by display name or exact email without leaking email PII.
  - **Deterministic Pair/DM IDs:** `friendships/{minUid_maxUid}` and `conversations/dm_{minUid_maxUid}` prevent duplicate friend requests/DMs and allow O(1) Firestore security rule friendship verification (`isAcceptedFriendship`). Group chats use `gc_<uuid>` with `memberIds` array, `lastReadAt` per-user timestamps, and append-only `messages` subcollection.
  - **Navigation Layout:** Kept 5-tab `NavigationBar` (`Bible | Search | Notes | Social | Profile`) and upgraded `/social` (`SocialHubScreen`) into a 3-tab hub (`Chats | Friends | Codes`) with unread chat & incoming friend request badges, plus gated routes `/friends/:uid`, `/chat/new-group`, and `/chat/:conversationId`.
- **Local DB:** `drift` + `sqlite3_flutter_libs` (`schemaVersion = 4` in `app_data.db` with `MockFriendships`, `MockConversations`, `MockMessages`, and offline `VerseBookmarks`; bundled read-only `assets/db/kjv.db` with 66 books / 31,102 verses + FTS5).
- **State/Routing:** `flutter_riverpod` + `go_router` (`StatefulShellRoute` with Bible/Search/Notes/Social/Profile tabs; Auth Gate redirects gated routes to `/auth/login` with `intendedRoute`).
- **UI imports:** `package:material_ui/material_ui.dart` (required by Flutter 3.50.1; `flutter/material.dart` is deprecated).

## Completed (Phase 1 & Phase 2 Firebase Migration)
- **Phase 1:** `lib/core/database/` (`kjv_database.dart`, `app_database.dart` + `.g.dart`, `database_providers.dart`), `lib/core/verse_link/` (`verse_anchor.dart`, `reference_parser.dart`), `lib/core/theme/`, `lib/features/bible_reader|search|notes/`, `scripts/build_kjv_db.py`, `assets/db/kjv.db`.
- **Firebase Provisioning & Rules (`kjv-bible-app-vitech`):**
  - Registered Android app `1:1001729803691:android:3288abe900f83526c3beee` (`com.example.bible_app`), Web app `1:1001729803691:web:ea453e177ab496e0c3beee` (required so Firebase Auth populates the Web `apiKey` in email verification & password reset links), and downloaded `android/app/google-services.json`.
  - Created `.firebaserc`, `firebase.json` (Auth Email/Password + Firestore), and `firestore.indexes.json` (`shared_note_packs` composite indexes on `(ownerId ASC, createdAt DESC)` and `(ownerId ASC, isPublic ASC, createdAt DESC)`).
  - Enabled `firestore.googleapis.com` & Email/Password Auth, created `(default)` Standard Firestore (`nam5`), and deployed `firestore.rules` + `firestore.indexes.json`.
- **Phase 2 FlutterFire Codebase:**
  - Configured `com.google.gms.google-services` (`4.4.2`) in `android/settings.gradle.kts` & `android/app/build.gradle.kts`; generated `lib/firebase_options.dart`.
  - Replaced `supabase_flutter` with `firebase_core: ^5.2.0`, `firebase_auth: ^7.1.0`, `cloud_firestore: ^7.2.0` and removed Supabase files.
  - Implemented `FirebaseAuthRepository`, `FirebaseNotesRemoteRepository` (`users/{uid}/notes/{noteId}`), `FirebaseProfileRepository` (`users/{uid}` + PII-free `public_profiles/{uid}`), and `FirebaseShareCodeRepository` (`shared_note_packs/{code}`).
  - Updated `AppConfig` (`BACKEND=firebase` default, `BACKEND=mock` toggle), `auth_providers.dart` (`isMockBackendProvider`), `main.dart`, `LoginScreen`, `RegisterScreen`, `ForgotPasswordScreen`, `OtpVerificationScreen` (dual-mode OTP + Firebase email-link verification UI), `ProfileScreen`, and `docs/FIREBASE_SETUP.md`.
  - Added offline `@` inline Scripture mention autocomplete & auto-commit (`lib/core/verse_link/verse_mention_parser.dart`, `lib/features/notes/verse_link_text_controller.dart`) in `NoteEditorScreen` and `NotesScreen`, plus flexible no-space parsing in `lib/core/verse_link/reference_parser.dart` (`exodu3:14`, `1pet2:9`): flexible spacing/casing (`@exodu3:14`, `@Exodus 3:14`, `@1`, `@1peter`), distinct blue inline link placeholders, automatic `VerseAnchor` attachment, cursor open-in-Reader action chip, and clickable Read/Preview mode.
- **Phase 3 Social Graph & Real-Time Chat (Modules 8 & 9):**
  - **Firebase Rules & Indexes Deployed (`kjv-bible-app-vitech`):** Delegated `firestore.rules` updates to `firestore-rules-author` (added `displayNameLower` on `public_profiles`, non-listable `email_lookups/{emailHash}`, state-machine `friendships/{pairId}`, friendship-/member-gated `conversations/{id}`, and append-only `messages/{msgId}`); added `friendships(participants CONTAINS, updatedAt DESC)` and `conversations(memberIds CONTAINS, updatedAt DESC)` composite indexes in `firestore.indexes.json` and deployed live (`+ Deploy complete!`).
  - **Profile & Drift v3:** Added `crypto: ^3.0.6`, `hashEmailForLookup`, `displayNameLower` + `email_lookups` writes/backfill in `FirebaseProfileRepository`; upgraded `AppDatabase` to `schemaVersion = 3` (`MockFriendships`, `MockConversations`, `MockMessages`) and regenerated `app_database.g.dart`; fixed `upsertNoteFromRemote` so remote sync echoes preserve local `isImported` and `sourceCode`.
  - **Module 8 (`lib/features/friends/`):** Created `friends_models.dart`, `friends_repository.dart` (`FirebaseFriendsRepository` + `MockFriendsRepository`), `friends_tab.dart` (search by name/exact email, incoming/outgoing requests, friends directory, blocked list), and `friend_profile_screen.dart` (non-PII profile, DM shortcut, Rule 5 Public-only code browser with Preview & One-Tap Offline Import).
  - **Module 9 (`lib/features/chat/`):** Created `chat_models.dart`, `chat_repository.dart` (`FirebaseChatRepository` + `MockChatRepository`), `chats_tab.dart` (real-time list with unread indicators, New DM sheet, New Group button), `create_group_chat_screen.dart`, and `chat_room_screen.dart` (real-time reversed stream, Sent/Delivered/Seen indicators, Group Info/Add/Rename/Leave, `+` in-chat clickable KJV Verse cards with offline snippets & Reader redirect, and clickable Note Share Code cards).
  - **Routing & Social Hub:** Upgraded `SocialHubScreen` to 3 tabs (`Chats | Friends | Codes` with badges) and added `/friends` & `/chat` to Auth Gate + routes `/friends/:uid`, `/chat/new-group`, `/chat/:conversationId` in `app_router.dart`.
- **Verification & Distribution (2026-11-21 / 2026-11-22):**
  - **v2 Bug Fixes & UX Enhancements (`version: 2.0.0+2`):**
    - Fixed keyboard closing on linked-verse backspace & focus jumping to empty Title in `NoteEditorScreen` (persistent `FocusNode`s, fixed widget slots, `TextFieldTapRegion`, non-focus-stealing suggestions/chips).
    - Enforced **1 share code per note** across `firestore.rules` (deployed live, immutable `noteIds` on `shared_note_packs/{code}`), `FirebaseShareCodeRepository`, `MockShareCodeRepository`, `ShareNotesScreen` (`View Code` lock on already-shared notes), and added share code `Delete` in `ProfileScreen`.
    - Added clickable separate **Book** & **Chapter** selectors (Reader AppBar/footer, `ScripturePickerSheet` breadcrumbs + book filter, `SearchScreen` Book/Chapter FTS5 filters), distinct **New Testament** teal vs **Old Testament** bronze `TestamentPalette`, offline `VerseBookmarks` (Drift v4) bidirectionally linked to Study Notes, **auto-save untitled drafts** (debounced + on exit), **Undo/Redo** toolbar buttons, and **3-step guided bottom suggestions** (`Book → Chapter → Verse`, max 3).
  - `flutter analyze`: **0 issues**.
  - `flutter test`: **33/33 passed** (including `ux_enhancements_test.dart` & updated `verse_mention_test.dart`).
  - **Release APKs & Google Drive (`vitech0418@gmail.com` → `KJV Bible App`, ID `1O0Vheaqf0g8nZK55aAl0N77oBdp6_90U`):**
    - v1.0.0: `KJV-Bible-App-v1.0.0.apk` (64.5 MB, ID `1bS-yMCAK8OmqnjQlPSrFEQs6Rr6Xgmi2`)
    - **v2.0.0 (`2.0.0+2`):** `KJV-Bible-App-v2.apk` (64.8 MB, ID `1RAKPt6TYg7mc0nlc6KGsLpzrGxwvJsny`, private by default)

## Known Issues / Notes
- Android `applicationId` is still `com.example.bible_app`; set a real one (and re-register Android app in Firebase) before store release.
- System `java` on PATH is 1.8; Gradle build succeeded using Android Studio's JDK. `share_plus` emits a Kotlin Gradle Plugin warning in Flutter 3.50.1.
- Drift warning about `references(Notes, #id)` is harmless.
- Windows Developer Mode is off on this machine, so `flutter pub add/remove` warns about Windows plugin symlink support (Android APK build & `flutter test` succeed normally).
- `NoteEditorScreen` and `ChatRoomScreen` verse-link jumps use `popUntil(isFirst)` then `context.go('/bible')`.

## Next Steps
1. **End-to-End Live Firebase Emulator Validation (Phases 2 & 3 Checklists):**
   - Run default live Firebase mode (`flutter run` on two emulators or emulator + device, or verify single-emulator multi-account flows with `flutter run --dart-define=BACKEND=mock`):
     1. Toggle Airplane Mode → cold launch directly into KJV Reader; tap Social/Profile → verify non-blocking `"You are Offline"` sheet.
     2. Register/verify User A, User B, and User C with real emails (or `'123456'` in mock mode); confirm guest notes migrate to Firestore.
     3. User A searches User B (by display name or exact email), sends friend request → User B accepts in Social → Friends.
     4. User A generates Code 1 (`Public`) and Code 2 (`Private`) → User B opens User A's Friend Profile, confirms **only Code 1** appears (Rule 5), taps **Import**, goes Offline, and taps imported verse links in Notes to verify offline Reader redirect (Rule 4).
     5. Exchange real-time 1-on-1 DM text, clickable KJV Verse card (tap → opens Reader), and Share Code card (tap → Preview & Import).
     6. Create a 3-user Group Chat (User A, B, C), verify live group messaging, inspect participants, rename, and leave.
2. **Optional / Future Improvements:**
   - Re-enable email verification or add Firebase Phone/Email OTP if moving beyond Spark free-tier testing.
   - Commit Phase 3 + auth bypass changes to Git.
   - Replace `com.example.bible_app` with a production Android `applicationId` and re-register in Firebase before Play Store release.
   - If iOS distribution is needed later: register iOS app in Firebase (`firebase_options.dart` + `GoogleService-Info.plist`) and build via macOS/Codemagic/GitHub Actions + Apple Developer TestFlight.
