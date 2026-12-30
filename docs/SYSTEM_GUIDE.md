# EBible — System Architecture & Code Guide

**Last updated:** 2026-12-30  
**Purpose:** A simple, straightforward guide to understand how **EBible** is designed (System Architecture), where everything lives (Code Structure), and how every class works under the hood (Class-by-Class Guide).  
> **Maintenance Rule:** This document is updated every time a new feature or architectural change is added.

---

## Part 1: System Architecture

### 1.1 The Big Idea (3 Core Rules)
The app is built around three simple ideas:
1. **Open Straight to the Bible (Guest-First):** When you open the app, there is **no login screen**. You land directly in the Bible Reader (KJV English + Tagalog *Ang Biblia 1905*) and can read, search, bookmark verses, and write study notes right away.
2. **Works 100% Offline First:** The entire 66-book King James Version (`kjv.db`) and 66-book Tagalog *Ang Dating Biblia 1905* (`tagalog.db`), the search engines, your bookmarks, and your personal notes are stored **on the phone** in local SQLite databases. Even in Airplane Mode, reading, switching translations, searching, and note-taking work at full speed.
3. **Login Only When You Need Cloud / Social (Just-in-Time Auth Gate):** You are only asked to sign in when you tap an **online** feature—like syncing notes to the cloud, generating/importing a Note Share Code, adding Friends, or chatting.

---

### 1.2 High-Level Architecture Diagram

```mermaid
flowchart TD
    User["User opens KJV Bible App"] --> Router["App Router & Auth Gate (GoRouter)"]

    subgraph Offline["100% Offline Core (Always Available)"]
        Reader["Module 1: KJV Bible Reader"]
        Search["Module 2: Search & Book/Chapter/Verse Picker"]
        Notes["Module 3: Smart Notes & Auto Verse Links"]
    end

    subgraph LocalStorage["On-Device Storage (Phone)"]
        KjvDb[("kjv.db & tagalog.db (Read-Only)\n66 Books • 31,102 Verses each • FTS5 Search")]
        AppDb[("app_data.db (Read/Write Drift SQLite)\nNotes • Verse Anchors • Bookmarks • Sync Queue")]
        Prefs[("SharedPreferences & SecureStorage\nTranslation • Theme • Font Size • Last Chapter • Session")]
    end

    subgraph Online["Online & Social Features (Requires Internet + Login)"]
        Auth["Module 5: Auth (Firebase Email / Mock OTP)"]
        Profile["Module 6: Profile & My Share Codes"]
        Codes["Module 7: Share & Import Note Codes"]
        Friends["Module 8: Friends & Public Code Browser"]
        Chat["Module 9: Real-Time Chat (1-on-1 DM & Groups)"]
    end

    subgraph Cloud["Firebase Cloud Backend (Spark Free Plan)"]
        FbAuth["Firebase Authentication"]
        Firestore[("Cloud Firestore\nusers • public_profiles • shared_note_packs\nfriendships • conversations/messages")]
    end

    Router -->|"Default Launch"| Reader
    Router --> Search
    Router --> Notes
    Router -->|"Module 4: Checks Internet & Login"| Online

    Reader --> KjvDb
    Reader --> AppDb
    Reader --> Prefs
    Search --> KjvDb
    Notes --> AppDb
    Notes --> KjvDb

    AppDb <-->|"Background SyncService"| Firestore
    Auth --> FbAuth
    Profile --> Firestore
    Codes --> Firestore
    Codes -->|"Imports copy locally"| AppDb
    Friends --> Firestore
    Chat <-->|"Real-Time Streams"| Firestore
```

---

### 1.3 How the 9 Modules Are Grouped

| Group | Module | Works Offline? | Needs Login? | What It Does |
| :--- | :--- | :--- | :--- | :--- |
| **A. Offline Core** | **1. Bible Reader (KJV & Tagalog)** | Yes (100%) | No | Displays KJV or Tagalog (*Ang Biblia 1905*) chapters & verses, compact floating `Prev | Ch | Next` pill, long-press multi-select (`Add Note`, `Link Note`, `Copy Link`, `Copy Text`), bookmarks, font size, and light/dark theme. |
| **A. Offline Core** | **2. Search & Picker** | Yes (100%) | No | Instant offline full-text search (FTS5) in KJV or Tagalog + bilingual reference parser + responsive `Book → Chapter → Verse` selector with OT/NT filters. |
| **B. Hybrid** | **3. Smart Notes** | Yes (100% local) | Only to cloud-sync | Create/edit notes, auto-attach verses typed in the text box, guided 3-step suggestions (max 3) **with or without `@`**, long-press multi-select (`Pin`, `Move`, `Delete`), and automatic cloud upload whenever signed in & online. |
| **B. Hybrid** | **4. Connectivity & Auth Gate** | Yes | System Controller | Watches internet status (`connectivity_plus`), intercepts taps on online tabs when offline/logged out, and runs background note sync. |
| **C. Online** | **5. Authentication** | No | Just-in-Time | Sign in, register, or reset password (live Firebase Email/Password + toggleable Mock Email/SMS OTP `'123456'`). Migrates guest notes on first login. |
| **C. Online** | **6. Profile & My Codes** | No | Yes | Edit display name/bio, trigger manual cloud sync, and toggle your generated share codes between `Public` and `Private` (or delete a code). |
| **C. Online** | **7. Note Share Codes** | Offline *after* import | Yes | Packages notes + verse links into a short code (e.g. `KJV-7X92-AB`, max 1 code per note). Importing a code saves an offline copy on your phone. |
| **C. Online** | **8. Friends System** | No | Yes | Find readers by name or exact email, send/accept friend requests, and browse/import a friend's `Public` note codes (`Private` codes are hidden). |
| **C. Online** | **9. Real-Time Chat** | No | Yes | 1-on-1 Direct Messages (DM) and Group Chats (GC) with clickable KJV verse cards and Note Share Code cards. |

---

### 1.4 Where Data Is Stored (The Storage Split)

To keep offline features fast and safe from network issues, data is split into four places:

1. **Bundled Bible Databases (`assets/db/kjv.db` & `assets/db/tagalog.db`):**
   - Copied once to the phone's local storage on first launch (`kjv_v1.db` and `tagalog_v1.db`).
   - **Read-only** SQLite databases containing all 66 books, 31,102 verses each (KJV 1769 & public-domain Tagalog *Ang Dating Biblia 1905*), and Unicode `FTS5` search indexes for instant offline keyword/phrase lookup.
2. **User Data Database (`app_data.db` via Drift SQLite):**
   - **Read/write** local SQLite database (`schemaVersion = 5`) on the phone.
   - Stores your `Notes` (including `category` and `isPinned`), `NoteVerseAnchors` (structured verse links with `verseStart` and optional `verseEnd`), `VerseBookmarks`, and `PendingSyncQueue` (offline changes waiting to sync to Firebase).
   - Also holds `Mock*` tables (`MockCloudNotes`, `MockSharedPacks`, `MockProfiles`, `MockFriendships`, `MockConversations`, `MockMessages`) used only during offline emulator/unit testing (`BACKEND=mock`).
3. **Lightweight Local Settings (`SharedPreferences` & `FlutterSecureStorage`):**
   - `SharedPreferences` remembers your last-read Book & Chapter, font size, and light/dark mode.
   - `FlutterSecureStorage` securely stores auth session tokens.
4. **Cloud Firestore (`kjv-bible-app-vitech` on Firebase Spark Plan):**
   - `users/{uid}`: Private account doc (contains email/phone PII; strictly owner-only).
   - `users/{uid}/notes/{noteId}`: Your synced cloud study notes (strictly owner-only).
   - `public_profiles/{uid}`: Non-PII public reader card (`displayName`, `bio`) for friend search.
   - `email_lookups/{sha256Email}`: Privacy-preserving SHA-256 hash lookup so users can find friends by exact email without exposing emails publicly.
   - `shared_note_packs/{code}`: Shared note packs (`Public` packs can be listed on a friend's profile; `Private` packs can only be fetched if you know the exact code).
   - `friendships/{minUid_maxUid}` & `conversations/{id}/messages/{msgId}`: Social graph and real-time chat rooms protected by `firestore.rules`.

---

### 1.5 How Key Flows Work Step-by-Step

#### Flow A: How Verse Links & Connected Verses Work (e.g., `Proverbs 13:1-4`)
Every verse link is saved as a structured **`VerseAnchor`** object:
```json
{
  "bookId": 20,
  "bookName": "Proverbs",
  "chapter": 13,
  "verseStart": 1,
  "verseEnd": 4
}
```
There are **3 ways** a `VerseAnchor` gets attached to a note:
1. **Automatic Text-Box Detection:** As you type or paste inside the note Title or Body (e.g., `Proverbs 13:1-4`, `Prov 3:5-6`, `1 Cor 13:4-7`, `John 3:16`, `Juan 3:16`, `Kawikaan 3:5-6`), `VerseMentionParser.extractAnchorsFromText()` validates the book, chapter, and verse numbers against the active Bible DB, highlights the reference in blue inside the editor, and automatically adds the verse chip above your note.
2. **Guided 3-Step Suggestion Bar (With or Without `@`, max 3):** Typing a book/reference directly (e.g. `Prov`, `Proverbs 13:`, `Juan 3:`) **or** typing `@` (e.g. `@ex`) opens a non-focus-stealing bottom bar above the keyboard (`1. Choose Book → 2. Choose Chapter → 3. Choose Verse`, capped at 3 items, including connected ranges like `Proverbs 13:1-4`).
3. **Reader Multi-Select & Manual Picker:** Long-press verses in the Bible Reader to multi-select and choose **Add Note**, **Link Note** (attaches to any existing note), **Copy Link** (copies only e.g. `Proverbs 3:1`), or **Copy Text**; or tap `Attach Verse` in the Note Editor.

When you tap **any** verse link (in a Note, Search result, Bookmark, or Chat message), `BibleReaderController.openAnchor()` loads that book and chapter, scrolls straight to `verseStart`, and highlights all verses from `verseStart` through `verseEnd`.

#### Flow B: How Offline Note Storage & Auto Cloud Sync Work
1. When you are **signed out (Guest mode)**, every note is stored **100% locally** in `app_data.db` (`ownerId == null`, zero network calls).
2. As soon as you **log in** (or launch the app while already signed in & online), `SyncService.syncNow()` automatically claims all local guest notes (`migrateGuestNotesToUser`), enqueues any unsynced user notes (`enqueueUnsyncedNotesForUser`), pushes them to Firestore `users/{uid}/notes/{noteId}`, and pulls any newer notes from other devices using **Last-Write-Wins** on UTC `updatedAt`.
3. While **signed in & online**, every create, auto-save, save, pin, category move, link-to-note, or soft-delete tags the note with your `ownerId` and triggers `SyncService.scheduleSync()` automatically in the background.

---

## Part 2: Code Structure

The project follows a **Feature-First** layout under `lib/`. Shared building blocks live in `lib/core/`, and each user-facing screen/module lives in its own folder under `lib/features/`.

### 2.1 Top-Level Project Layout

```text
Bible_App/
├── assets/db/kjv.db                 # Bundled 66-book KJV SQLite + FTS5 database
├── assets/db/tagalog.db             # Bundled 66-book Tagalog (Ang Dating Biblia 1905) SQLite + FTS5 database
├── assets/icon/                     # Full-bleed EBible icon sources (no whitespace) for flutter_launcher_icons
├── scripts/build_kjv_db.py          # Python script that built & verified assets/db/kjv.db
├── scripts/build_tagalog_db.py      # Python script that built & verified assets/db/tagalog.db
├── firestore.rules                  # Cloud Firestore security & privacy rules
├── firestore.indexes.json           # Composite Firestore indexes for codes, friends & chat
├── firebase.json                    # Firebase CLI configuration
├── .claude/skills/handoff/          # Chat-to-chat handoff skill (Claude Code; mirrored in .agents/skills/handoff/)
├── docs/
│   ├── SYSTEM_GUIDE.md              # This architecture & code guide (kept up to date)
│   ├── SYSTEM_SPECIFICATION.md      # Original 9-module master specification
│   ├── PROGRESS.md                  # Session handoff log & verification checklist
│   └── FIREBASE_SETUP.md            # Firebase project & test account reference
├── lib/
│   ├── main.dart                    # App startup: opens DBs, initializes Firebase, launches UI
│   ├── firebase_options.dart        # Generated FlutterFire project keys
│   ├── core/                        # Shared infrastructure (DB, theme, routing, verse parser)
│   └── features/                    # The 8 feature folders (Modules 1–3 & 5–9)
└── test/                            # Unit & widget tests (44 tests covering all modules)
```

---

### 2.2 Inside `lib/core/` (Shared Foundation)

| Folder / File | What It Does in Plain English |
| :--- | :--- |
| `lib/main.dart` | Copies `assets/db/kjv.db` to local storage on first run, opens `KjvDatabase` and `AppDatabase`, initializes Firebase, and starts `KjvBibleApp` directly at `/bible`. |
| `core/config/app_config.dart` | Controls whether the app runs against live **Firebase** (`BACKEND=firebase`, default) or the offline emulator **Mock** backend (`BACKEND=mock`). |
| `core/connectivity/connectivity_provider.dart` | Listens to live internet changes (`connectivity_plus`) and triggers background note sync as soon as the device comes online. |
| `core/connectivity/connectivity_banner.dart` | Shows the minimal `"Offline Mode"` top strip when disconnected and the `"You are Offline"` bottom sheet if a user taps an online-only tab while offline. |
| `core/database/bible_translation.dart` | `BibleTranslation` enum (`kjv`, `tagalog`) mapping codes, labels (`KJV` / `TAG`), citation tags, and bundled asset/local filenames. |
| `core/database/kjv_database.dart` | Read-only SQLite helper for `kjv.db` and `tagalog.db`: loads 66 books, chapter verses, verse counts, and runs Unicode `FTS5` full-text searches. |
| `core/database/app_database.dart` | Drift SQLite database (`schemaVersion = 6`): manages `Notes` (`ownerId`, `isPinned`, `category`, soft deletes), `NoteVerseAnchors`, `VerseBookmarks`, `PendingSyncQueue`, `CustomReadingPlans`, `ReadingPlanEnrollments`, `ReadingPlanDayCompletions`, `appendAnchorsToNote`, `enqueueUnsyncedNotesForUser`, and bulk multi-select actions. |
| `core/database/database_providers.dart` | Riverpod providers exposing `kjvDatabaseProvider`, `extraBibleDatabasesProvider`, `activeBibleDatabaseProvider`, and `appDatabaseProvider`. |
| `core/routing/auth_gate.dart` | Module 4 logic (`evaluateAuthGate` & `guardOnlineAction`): decides whether an action is `allowed`, `offline`, or `needsLogin`, and remembers `intendedRoute` so you land where you wanted after signing in. |
| `core/routing/app_router.dart` | `GoRouter` setup + responsive `AppShell` (5-tab `NavigationBar` that adapts height on compact phones and hides cleanly during Bible Reader or Notes multi-select mode) plus offline `/plans`, `/plans/create`, and `/plans/:planId` routes. |
| `core/theme/app_theme.dart` | Minimalist **3 Main + 1 Sub** color system (`AppColors` with AA-contrast `lightInkMuted`, `AppTheme.light()`, `AppTheme.dark()`, and `TestamentPalette`). |
| `core/theme/responsive.dart` | Responsive layout breakpoints (`ResponsiveLayout`, `ResponsiveContext` extension, `AdaptiveContent`) adapting padding, grid columns, reader font scale, and centered tablet widths from 320dp phones up to tablets. |
| `core/theme/reader_settings_provider.dart` | Saves and loads Reader preferences (`fontSize`, `isDarkMode`, `translation`, `showVerseOfTheDay`, `lastBookId`, `lastChapter`) in `SharedPreferences`. |
| `core/verse_link/verse_anchor.dart` | `VerseAnchor` data model + `collapseVersesToAnchors()` / `formatAsLinkText()` helpers for multi-select verse ranges and link-only copying, plus `BibleBook` metadata. |
| `core/verse_link/reference_parser.dart` | Bilingual (English & Tagalog) reference parser for direct search queries like `"John 3:16"`, `"Juan 3:16"`, `"Kawikaan 3:5-6"`, or `"Proverbs 13:1-4"`. |
| `core/verse_link/verse_mention_parser.dart` | Powers guided 3-step verse autocomplete **both with and without `@`** (capped at 3, English & Tagalog aliases) plus automatic plain-text verse detection (`extractAnchorsFromText` & `findInlineVerseLinks`). |

---

### 2.3 Inside `lib/features/` (User-Facing Modules)

#### 1. `features/bible_reader/` (Module 1 — KJV Bible Reader)
- `bible_reader_controller.dart`: Holds current Book, Chapter, verse list, and highlighted verse range (`highlightedVerseStart`..`highlightedVerseEnd`); handles Next/Previous chapter navigation and `openAnchor()`.
- `bible_reader_screen.dart`: The main reading screen with clickable Book & Chapter pills in the top bar, verse highlighting, inline linked-note badges, a Bookmarks drawer, display settings (font size & dark theme), and a verse action sheet with a `Connected verses` (`-` / `+`) range stepper.

#### 2. `features/search/` (Module 2 — Search & Passage Picker)
- `bible_search_controller.dart`: Combines direct reference parsing (`ReferenceParser`) with SQLite `FTS5` keyword/phrase search, plus Book, Chapter, and Testament (`All / OT / NT`) filters.
- `search_screen.dart`: Pill search bar, Book/Chapter filter chips, direct `"Go to ..."` reference card, search results list, and 66-book browser.
- `scripture_picker_sheet.dart`: Reusable `Book → Chapter → Verse` modal bottom sheet with clickable breadcrumbs, book search filter, OT/NT filter, and connected verse range selection (tap start & end verse to attach e.g. `Proverbs 13:1-4`).

#### 3. `features/notes/` (Module 3 — Smart Notes & Cloud Sync)
- `notes_controller.dart`: Riverpod state for category filter (`All`, `Imported`, `General`, `Study`, `Devotional`, `Sermon`, `Prayer`), search query, active notes stream, and `notesSelectionActiveProvider`.
- `notes_screen.dart`: Minimalist Notes list with pill search bar, `All ▾` category dropdown, borderless white cards (`Title`, 1-line preview, `• Category  Time`, verse pills), and **long-press multi-select mode** (top `< N selected` bar with select-all toggle, right-side circular checkboxes, and bottom `Pin | Move | Delete` bar).
- `note_editor_screen.dart`: Minimalist borderless canvas with `Undo`, `Redo`, `Pin`, `Read links`, `Delete`, and `Save ✓` in the top bar, borderless `Title`, tappable `• Category | Time` row, inline verse chips + `Attach Verse`, large borderless writing box, live automatic attachment of verses typed in the text box, debounced/exit draft auto-save, and bottom `@` suggestion bar.
- `verse_link_text_controller.dart`: Custom `TextEditingController` and `VerseLinkRichText` widget that color inline verse references (like `Proverbs 13:1-4`) in primary blue and make them tappable.
- `sync/notes_remote_repository.dart` & `sync/sync_service.dart`: Pushes and pulls notes (including `isPinned` and `anchors`) between local SQLite and Cloud Firestore `users/{uid}/notes`.

#### 4. `features/auth/` (Module 5 — Just-in-Time Authentication)
- `auth_models.dart` & `auth_repository.dart`: Common auth interfaces (`AuthSession`, `OtpChannel`, `AuthRepository`).
- `firebase_auth_repository.dart`: Live Firebase Authentication implementation.
- `mock_auth_repository.dart`: Offline emulator dev mode accepting `'123456'` for both Email OTP and SMS OTP.
- `auth_providers.dart`: Wires up `authRepositoryProvider`, `authSessionProvider`, and `postLoginHandoffProvider` (which migrates guest notes and redirects to `intendedRoute` after login).
- `login_screen.dart`, `register_screen.dart`, `forgot_password_screen.dart`, `otp_verification_screen.dart`: Minimalist auth screens, always offering a `"Continue as Guest"` button so the offline Bible is never blocked.

#### 5. `features/profile/` (Module 6 — Profile & Code Visibility)
- `profile_repository.dart`: Reads and updates `users/{uid}` (private) and `public_profiles/{uid}` (non-PII public profile) + `email_lookups/{sha256Email}`.
- `profile_screen.dart`: Edit display name & bio, check/trigger Cloud Sync, toggle your generated share codes between `Public` and `Private`, copy/share/delete codes, reset password, or sign out.

#### 6. `features/share_codes/` (Module 7 — Note Sharing & Importing)
- `share_code_models.dart` & `share_code_repository.dart`: Generates unique `KJV-XXXX-XX` share packs in Firestore `shared_note_packs/{code}` (enforcing 1 share code per note via `noteIds`) and imports shared packs into local SQLite with all `VerseAnchor`s intact.
- `share_notes_screen.dart`: Select unshared notes (or view existing code for already-shared notes), choose `Public` or `Private`, and generate a share code.
- `import_code_screen.dart`: Enter or preview a `KJV-XXXX-XX` code and import its notes for offline reading.
- `social_hub_screen.dart`: The 3-tab Social screen (`Chats | Friends | Codes`) with unread message and friend request badges.

#### 7. `features/friends/` (Module 8 — Friends & Public Code Discovery)
- `friends_models.dart` & `friends_repository.dart`: Searches users by name prefix (`displayNameLower`) or exact SHA-256 email hash, and manages `friendships/{minUid_maxUid}` (`pending`, `accepted`, `blocked`).
- `friends_tab.dart`: Search bar, Incoming Requests, Sent Requests, My Friends list (with quick DM button), and Blocked list.
- `friend_profile_screen.dart`: Shows a friend's public profile, DM button, and their `Public` note codes with one-tap `Preview` and `Import`.

#### `features/verse_of_the_day/` (Daily Rotating Verse of the Day — Offline)
- `verse_of_the_day_catalog.dart`: Curated 565-entry daily Scripture pool (`VerseOfTheDayCatalog`) rotating deterministically by local calendar date and resolving against `activeBibleDatabaseProvider` (KJV & Tagalog).
- `verse_of_the_day_provider.dart`: Riverpod providers (`todayDateProvider`, `verseOfTheDayProvider`, `recentVersesOfTheDayProvider`).
- `verse_of_the_day_card.dart`: Minimalist collapsible card at the top of `BibleReaderScreen` (`Read`, `Save` bookmark, `Note`, `Card` share-card sheet with 4 3+1 themes and 7-day history).

#### `features/reading_plans/` (Popular Reading Plan Templates & Custom Plan Builder — Offline)
- `reading_plan_models.dart`: `ReadingPassage`, `ReadingPlanDay`, `ReadingPlan`, `ReadingPlanProgress` (with streak calculation), and `ReadingScheduleGenerator` (auto-distributes selected books across target days).
- `reading_plan_templates.dart`: 6 offline reading plan templates (*Peace & Trust* 7d, *Faith & Prayer* 7d, *The Gospels in 30 Days*, *Psalms & Proverbs* 30d, *New Testament in 90 Days*, and *Chronological Bible 1 Year* covering all 1,189 chapters).
- `reading_plans_provider.dart`: Reactive providers for custom plans, enrollments, completions, streaks, and `activePlanReadingContextProvider` (powers the Reader's quick `"Complete Day"` banner).
- `reading_plans_screen.dart`, `reading_plan_detail_screen.dart` & `create_reading_plan_screen.dart`: Minimalist Reading Plans hub with duration filters, active plan progress/streak card, forgiving catch-up, full day-by-day checklist, and custom plan builder (Auto-Schedule + Day-by-Day modes).

#### 9. `features/chat/` (Module 9 — Real-Time 1-on-1 DM & Group Chat)
- `chat_models.dart` & `chat_repository.dart`: Streams real-time conversations (`dm_{minUid_maxUid}` and `gc_{uuid}`) and append-only `messages` (`text`, `verse`, `share_code`, `system`) with per-member `lastReadAt` timestamps.
- `chats_tab.dart`: Real-time conversation list with unread indicators, `New DM`, and `New Group` buttons.
- `create_group_chat_screen.dart`: Pick a group name and invite accepted friends.
- `chat_room_screen.dart`: Live chat room with Sent/Delivered/Seen status, `+` attachment menu to send clickable KJV Verse cards or Note Share Code cards, and group management (add members, rename, leave).

---

### 2.4 How a Feature Connects Together (Mental Model)

Every feature in this codebase follows the same 3-layer pattern:
1. **Data / Repository Layer (`*_database.dart` or `*_repository.dart`):** Talks to SQLite (`AppDatabase` / `KjvDatabase`) or Cloud Firestore.
2. **State / Controller Layer (`*_controller.dart` or `*_providers.dart`):** Uses **Riverpod** (`Provider`, `StreamProvider`, `StateNotifierProvider`) to expose reactive state to the UI.
3. **Screen Layer (`*_screen.dart` or `*_tab.dart`):** Flutter `ConsumerWidget` / `ConsumerStatefulWidget` that watches Riverpod providers and renders minimalist Material 3 UI using `AppTheme`.

---

## Part 3: Detailed Class-by-Class Code Guide

This section walks through **every class in `lib/`**, grouped in the order the app boots and runs: **Startup & Core** first, followed by **Modules 1–9**.

---

### 3.1 Startup, Config, Connectivity & Routing

#### `lib/main.dart`
- **`main()` (top-level entry function):** Runs before any widget renders. It loads `SharedPreferences`, copies/opens both `KjvDatabase` (`assets/db/kjv.db`) and Tagalog `Ang Dating Biblia` (`assets/db/tagalog.db`), opens `AppDatabase`, tries to initialize Firebase (silently falling back to offline/mock if Firebase init fails so launch is never blocked), initializes the chosen `AuthRepository`, and injects all of them into Riverpod's `ProviderScope`.
- **`KjvBibleApp` (`ConsumerStatefulWidget`):** The root `MaterialApp.router` (`title: 'EBible'`).
  - Watches `readerSettingsProvider` for light/dark `ThemeMode` and `appRouterProvider` for navigation, and clamps system `MediaQuery.textScaler` (`0.85..1.35`) so accessibility font settings stay overflow-free on small screens.
  - Triggers background `SyncService.syncNow()` on launch when already authenticated & online, plus listens to `isOnlineProvider` and `authSessionProvider` to automatically migrate guest notes and sync whenever connectivity or login changes.

#### `lib/core/config/app_config.dart`
- **`AppConfig`:** Reads the compile-time `--dart-define=BACKEND=...` flag (`firebase` by default; `mock` for offline/dev testing). Exposes `isMockBackend` and `isLiveFirebase`.

#### `lib/core/connectivity/`
- **`ConnectivityBanner` (`connectivity_banner.dart`):** Watches `isOnlineProvider`. Returns `SizedBox.shrink()` when online, or renders a quiet `"Offline Mode"` strip at the top of `AppShell` when offline.
- **`showOfflineNoticeSheet()` (`connectivity_banner.dart`):** Helper function that displays the non-blocking `"You are Offline"` bottom sheet with a `"Continue Reading"` button when a user taps an online-only tab while disconnected.
- **`connectivityStreamProvider` & `isOnlineProvider` (`connectivity_provider.dart`):** Wraps `connectivity_plus` into a simple `bool` (`true` = network interface active, `false` = offline) without making outbound network pings.

#### `lib/core/routing/`
- **`GateResult` (`auth_gate.dart`):** Enum (`allowed`, `offline`, `needsLogin`) representing the outcome of checking an online feature tap.
- **`evaluateAuthGate()` & `guardOnlineAction()` (`auth_gate.dart`):** Module 4's core gatekeeper. If offline → shows `showOfflineNoticeSheet` and returns `false`. If online but logged out → saves the target path into `intendedRouteProvider`, pushes `/auth/login`, and returns `false`. Otherwise returns `true`.
- **`appRouterProvider` (`app_router.dart`):** Builds the `GoRouter` instance starting at `/bible`. Its `redirect` guard protects `/social`, `/profile`, `/share`, `/import-code`, `/friends`, and `/chat`, and wires all 5 bottom-nav tabs inside a `StatefulShellRoute.indexedStack` plus pushed screens (`/auth/*`, `/share`, `/import-code`, `/friends/:uid`, `/chat/*`).
- **`AppShell` (`app_router.dart`):** The outer `Scaffold` wrapping the responsive 5-tab `NavigationBar` (`Bible`, `Search`, `Notes`, `Social`, `Profile`) and top `ConnectivityBanner`. Automatically hides the 5-tab bar when either `readerSelectionActiveProvider` (Bible verse multi-select) or `notesSelectionActiveProvider` (Notes multi-select) is `true`.

---

### 3.2 Theme, Responsive Sizing & Reader Preferences (`lib/core/theme/`)

- **`AppColors` (`app_theme.dart`):** Central color constants enforcing the **3 Main + 1 Sub** minimalist palette for both light and dark modes (with WCAG AA-compliant `lightInkMuted: #5F6672`).
- **`AppTheme` (`app_theme.dart`):** Builds `AppTheme.light()` and `AppTheme.dark()` `ThemeData` (flat AppBars, borderless rounded cards, pill input decoration, clean `NavigationBarThemeData`, dialogs, and bottom sheets).
- **`TestamentPalette` (`app_theme.dart`):** Maps Old Testament books (`bookId < 40`) to the warm bronze **Sub Color** and New Testament books (`bookId >= 40`) to the calm blue **Primary Color** (`of`, `forTestamentCode`, `forBookId`).
- **`ResponsiveLayout`, `ResponsiveContext` & `AdaptiveContent` (`responsive.dart`):** Shared responsive breakpoints (`360dp` compact phones, `600dp` tablets, `720dp` max centered reading column) powering adaptive padding, dynamic `LayoutBuilder` grid column counts, and balanced scaled Bible font sizes across all mobile device sizes.
- **`ReaderSettings` (`reader_settings_provider.dart`):** Immutable snapshot holding `fontSize` (default `18.0`), `isDarkMode`, `translation` (`BibleTranslation.kjv` or `BibleTranslation.tagalog`), `lastBookId`, and `lastChapter`.
- **`ReaderSettingsNotifier` (`reader_settings_provider.dart`):** `StateNotifier<ReaderSettings>` that loads initial values from `SharedPreferences` and persists updates via `setFontSize()` (clamped `14..28`), `setDarkMode()`, `setTranslation()`, and `saveLastPassage()`.

---

### 3.3 Databases (`lib/core/database/`)

#### `kjv_database.dart` (Read-Only Bundled Bible)
- **`BibleVerse`:** Data class representing a single KJV verse (`id`, `bookId`, `chapter`, `verse`, `text`).
- **`BibleSearchResult`:** Data class returned by full-text search (`bookId`, `bookName`, `abbrev`, `chapter`, `verse`, `text`) with `toAnchor()` to jump straight into the Reader.
- **`KjvDatabase`:** Wraps `sqlite3.Database` in read-only mode.
  - `openFromAssets()`: Copies `assets/db/kjv.db` atomically (`kjv_v1.db.tmp` → `kjv_v1.db`) to local app documents on first launch.
  - `openFile(path)`: Opens a local file directly (used by unit/widget tests).
  - `getBooks()`, `getBookById()`, `getChapterVerses()`, `getChapterVerseCount()`: Fast synchronous SQLite lookups.
  - `searchVerses()` & `buildFtsQuery()`: Sanitizes user input into safe SQLite `FTS5` `MATCH` queries (supporting single words, quoted exact phrases, `AND` multi-word search, testament/book/chapter filters, and BM25 ranking).

#### `app_database.dart` (Read/Write User Data via Drift, `schemaVersion = 5`)
- **Core SQLite Tables (`Table` subclasses):**
  - **`Notes`:** Stores user and imported notes (`id` UUID v4, nullable `ownerId`, `title`, `body`, `category`, `isPinned`, `isImported`, `sourceCode`, `createdAt`, `updatedAt`, `isDeleted`, `syncStatus`).
  - **`NoteVerseAnchors`:** Child table linked to `Notes.id` (cascade delete) storing structured verse links (`bookId`, `bookName`, `chapter`, `verseStart`, nullable `verseEnd`, `sortOrder`).
  - **`PendingSyncQueue`:** Local queue (`entityType`, `entityId`, `operation: 'upsert' | 'delete'`, `queuedAt`) of changes waiting to sync to Firestore.
  - **`VerseBookmarks`:** Offline bookmarks keyed by `${bookId}_${chapter}_${verseStart}` with optional `verseEnd` and `noteId` link.
- **Mock-Mode SQLite Tables** (used ONLY when `BACKEND=mock` or in tests):
  - **`MockCloudNotes`**, **`MockSharedPacks`**, **`MockProfiles`**, **`MockFriendships`**, **`MockConversations`**, **`MockMessages`**.
- **Composite Data Models:**
  - **`NoteWithAnchors`:** Pairs a `Note` row with its ordered `List<VerseAnchor>`.
  - **`BookmarkWithNotes`:** Pairs a `VerseBookmark` row with all active `NoteWithAnchors` linked to that verse.
  - **`SharedNoteDraft`:** Lightweight blueprint used when importing a shared note pack into local SQLite.
- **`AppDatabase` (`_$AppDatabase`):** Main Drift database class managing migrations (`v1 → v5`) and all local CRUD queries:
  - *Reading notes:* `watchActiveNotes()` (orders `isPinned DESC, updatedAt DESC`, filters by category/imported/search query), `getAllActiveNotes()`, `getNoteById()`, `getNotesWithAnchorsByIds()`.
  - *Writing & multi-select:* `upsertNote()`, `softDeleteNote()`, `softDeleteNotes()`, `setNotesCategory()`, `setNotesPinned()` — all transactional and automatically enqueueing `PendingSyncQueue` items.
  - *Sync & import:* `migrateGuestNotesToUser()`, `markNotesSynced()`, `upsertNoteFromRemote()` (Last-Write-Wins on UTC `updatedAt`), `importSharedPackNotes()`, `clearSyncedNotesForUser()`, `watchPendingSyncCount()`, `getPendingQueue()`.
  - *Bookmarks:* `upsertBookmark()`, `linkBookmarkToNote()`, `removeBookmark()`, `watchChapterBookmarks()`, `watchAllBookmarksWithNotes()`, `watchChapterLinkedNotes()`.

---

### 3.4 Verse Linking & Reference Parsing (`lib/core/verse_link/`)

- **`VerseAnchor` (`verse_anchor.dart`):** Structured reference (`id?`, `bookId`, `bookName`, `chapter`, `verseStart`, `verseEnd?`). `verseStart == 0` means whole chapter; `verseEnd > verseStart` formats `displayLabel` as a connected range (`Proverbs 13:1-4`). Handles JSON serialization (`toJson`/`fromJson`) and value equality (`==` / `hashCode`).
- **`BibleBook` (`verse_anchor.dart`):** Immutable metadata for each of the 66 books (`id`, `name`, `abbrev`, `testament`, `chapterCount`, `verseCount`).
- **`ReferenceParser` (`reference_parser.dart`):** Static parser used by Search (`parse(input, books)`). Recognizes book names, abbreviations (`Gen`, `1 Cor`, `Ps`), chapters, single verses, and verse ranges (`1 Cor 13:4-7`).
- **Mention & Auto-Attach Models (`verse_mention_parser.dart`):**
  - **`ActiveMention`:** Tracks an in-progress `@...` span (`start`, `end`, `query`) at the cursor.
  - **`VerseSuggestionStage`:** Enum (`book`, `chapter`, `verse`) driving the 3-step guided suggestion bar.
  - **`VerseMentionSuggestion`:** One suggestion item with `stage`, `book`, `anchor?`, `label`, `subtitle?`, and `insertionToken` (`@Exodus ` → `@Exodus 3:` → `Exodus 3:14`).
  - **`AutoCommitResult`:** Returned when typing space/newline/punctuation completes a valid `@` mention (`newText`, `newCursorOffset`, `anchor`).
  - **`InlineVerseMatch`:** A detected verse reference span inside note text (`start`, `end`, `anchor`, `matchedText`).
- **`VerseMentionParser` (`verse_mention_parser.dart`):** Core offline parsing engine:
  - `detectActiveMention()`: Finds an active `@` token before the cursor while ignoring email addresses.
  - `suggest()`: Generates up to 3 guided `Book → Chapter → Verse` suggestions, including connected verse ranges (`@Proverbs 13:1-` → `1-2`, `1-3`, `1-4`; `@Proverbs 13:5-1` → `5-10`, `5-11`, `5-12`).
  - `tryAutoCommit()` & `resolveAllMentions()`: Converts finished `@` tokens into clean canonical text + attaches their `VerseAnchor`.
  - `findInlineVerseLinks()` & `extractAnchorsFromText()`: Uses a compiled longest-first book + safe-alias regex validated against `KjvDatabase` to detect plain-text single verses, connected ranges (`Proverbs 13:1-4`, `1 Cor 13:4-7`), and capitalized chapters without false positives on English words (`is`, `am`, `he`, `so`, `PS 5`).

---

### 3.5 Module 1 — KJV Bible Reader (`lib/features/bible_reader/`)

- **`BibleReaderState` (`bible_reader_controller.dart`):** Holds the currently displayed `book`, `chapter`, `verses`, optional highlight range (`highlightedVerseStart`..`highlightedVerseEnd`), and `highlightToken` (incremented on every jump so repeated redirects still scroll). Helper `isVerseHighlighted(verseNumber)` checks if a verse falls within the highlighted range.
- **`BibleReaderController` (`bible_reader_controller.dart`):** `StateNotifier<BibleReaderState>`. Loads the last-read chapter on launch, switches seamlessly between KJV and Tagalog via `setDatabase()` while keeping the exact current book/chapter/highlight, and handles `openPassage()`, `openAnchor()`, `nextChapter()`, `previousChapter()`, and `clearHighlight()`. Also exposes `readerSelectionActiveProvider`.
- **`BibleReaderScreen` (`bible_reader_screen.dart`):** Main launch screen (`ConsumerStatefulWidget`).
  - Renders compact Book, Chapter, and `KJV`/`TAG` version toggle pills in the AppBar, Bookmarks sheet (`_showBookmarksSheet`), Display Settings sheet (`_showDisplaySettings` with KJV/Tagalog `SegmentedButton`, dark theme, and font size), and single-verse action sheet (`_showVerseActions` with `Add Note`, `Link to Note`, `Copy Link`, `Bookmark`, `Copy Verse`, `Connected verses` stepper, and `Select Multiple`).
  - Supports **long-press multi-select of verses** (`_VerseSelectionBottomBar`) with **Add Note**, **Link Note** (`_showLinkToNoteSheet` searchable note picker), **Copy Link** (copies strictly e.g. `Proverbs 3:1` or `Proverbs 3:1-4`), and **Copy Text**.
- **`_VerseTile` (`bible_reader_screen.dart`):** Renders one verse with optional selection checkbox/tint, bookmark icon, superscript verse number, highlight background, and clickable inline Study Note chips.
- **`_ChapterFooterBar` (`bible_reader_screen.dart`):** Compact floating bottom capsule pill (`< Prev | X / Y | Next >`) that minimizes unused space and hides during verse multi-select.

---

### 3.6 Module 2 — Search & Passage Picker (`lib/features/search/`)

- **`TestamentFilter` (`bible_search_controller.dart`):** Enum (`all`, `ot`, `nt`).
- **`BibleSearchState` (`bible_search_controller.dart`):** Holds `query`, `testament`, `selectedBook`, `selectedChapter`, `exactPhrase`, `parsedReference`, `results`, and `elapsedMs`.
- **`BibleSearchController` (`bible_search_controller.dart`):** `StateNotifier<BibleSearchState>` coordinating `ReferenceParser.parse()` and `KjvDatabase.searchVerses()` whenever the query or any filter changes (`updateQuery`, `setTestamentFilter`, `setBookFilter`, `setChapterFilter`, `setExactPhrase`, `clear`).
- **`SearchScreen` (`search_screen.dart`):** Displays the pill search bar, Book/Chapter/Exact-phrase/Testament filter chips, direct `"Go to ..."` reference card, FTS5 search results, or the 66-book browser when the query is empty.
- **`ScripturePickerStep` (`scripture_picker_sheet.dart`):** Enum (`book`, `chapter`, `verse`).
- **`ScripturePickerSheet` (`scripture_picker_sheet.dart`):** Reusable modal bottom sheet (`ScripturePickerSheet.show(...)`, `useRootNavigator: true`) with clickable breadcrumbs, quick book filter, OT/NT & A–Z sorting, chapter grid, and verse grid supporting single verses, whole chapters, and highlighted connected ranges (`_rangeStart`..`_rangeEnd` with `Attach <range>` confirmation).

---

### 3.7 Module 3 — Smart Notes & Cloud Sync (`lib/features/notes/`)

- **Providers (`notes_controller.dart`):** `noteCategories`, `selectedNoteCategoryProvider`, `notesSearchQueryProvider`, `notesSelectionActiveProvider` (tells `AppShell` when to hide the 5-tab nav), and `activeNotesStreamProvider`.
- **`NotesScreen` (`notes_screen.dart`):** Minimalist Notes list matching the clean card layout:
  - Manages `_selectedIds` for long-press multi-select, top `< N selected` + Select All AppBar, pill search bar, `All ▾` category dropdown, and bulk actions (`_togglePinSelected`, `_showBulkCategorySheet`, `_confirmBulkDelete`).
  - **`_SelectionBottomBar` & `_BottomActionItem`:** Clean bottom bar (`Pin`/`Unpin`, `Move`, `Delete`) shown during multi-select.
  - **`_NoteCard`:** Renders one rounded white note card (optional pin icon, bold title, 1-line `VerseLinkRichText` preview, `• Category  Time` metadata, compact verse pills, and right-side circular checkbox during selection).
- **`_EditorSnapshot` (`note_editor_screen.dart`):** Immutable Undo/Redo checkpoint capturing `title`, `body`, cursor selections, `manualAnchors`, `dismissedAutoAnchors`, and merged `anchors`.
- **`NoteEditorScreen` (`note_editor_screen.dart`):** Spacious borderless writing screen:
  - Keeps `_manualAnchors` (from Picker / Reader) separate from auto-detected text anchors (`_detectAnchorsInFields` + `_refreshAutoAnchors`) and `_dismissedAutoAnchors` (when user taps `×`), merging them cleanly without stale chips.
  - Handles debounced + exit (`PopScope`) draft auto-save (`_saveDraftSilently`), snapshot Undo/Redo (`_undo`/`_redo`), `@` 3-step bottom suggestion bar (`_buildBottomSuggestionsBar`), Read/Preview mode, Pin toggle, and category bottom sheet (`_pickCategory`).
- **`VerseLinkTextEditingController` (`verse_link_text_controller.dart`):** Subclasses `TextEditingController` and overrides `buildTextSpan()` to style inline verse links (via `VerseMentionParser.findInlineVerseLinks`) in primary blue and active `@` mentions in highlight tint.
- **`VerseLinkRichText` (`verse_link_text_controller.dart`):** Read-only rich text widget that attaches `TapGestureRecognizer`s to every detected verse link span and cleans them up on dispose.
- **Sync Classes (`lib/features/notes/sync/`):**
  - **`RemoteNotePayload` (`notes_remote_repository.dart`):** Serialization bridge between local notes and Firestore `users/{uid}/notes/{noteId}` (`toFirestore`/`fromFirestore`, including `isPinned`, `anchors`, and Firestore `Timestamp`).
  - **`NotesRemoteRepository` (`notes_remote_repository.dart`):** Abstract interface (`upsertNotes`, `fetchChangesSince`).
  - **`MockNotesRemoteRepository` & `FirebaseNotesRemoteRepository`:** Drift-backed mock implementation vs. batched Cloud Firestore implementation (450 writes/batch).
  - **`SyncStatusState` & `SyncService` (`sync_service.dart`):** `StateNotifier<SyncStatusState>` whose `syncNow()` pushes pending local changes from `PendingSyncQueue` (including soft-deletes) and pulls newer remote notes via Last-Write-Wins.

---

### 3.8 Module 5 — Authentication (`lib/features/auth/`)

- **Models & Exceptions (`auth_models.dart`):**
  - **`OtpChannel`** (`email`, `sms`) and **`OtpPurpose`** (`registration`, `passwordReset`).
  - **`AuthSession`:** Active signed-in user identity (`userId`, `displayName`, `email`, `phone`, `isMock`, `initials`, JSON serialization).
  - **`AuthException` & `EmailVerificationRequiredException`:** Typed user-friendly auth errors.
- **Session Storage (`secure_session_store.dart`):**
  - **`SessionStorage`:** Abstract key-value token store (`read`, `write`, `delete`).
  - **`FlutterSecureSessionStorage`:** Production encrypted storage using `flutter_secure_storage`.
  - **`InMemorySessionStorage`:** Headless in-memory implementation for unit/widget tests.
- **Repositories:**
  - **`AuthRepository` (`auth_repository.dart`):** Abstract contract covering `initialize`, `register`, `verifyRegistrationOtp`, `completeEmailLinkVerification`, `login`, `requestPasswordReset`, `resetPassword`, `resendOtp`, `updateDisplayName`, and `signOut`.
  - **`FirebaseAuthRepository` (`firebase_auth_repository.dart`):** Live Firebase Auth Email+Password implementation (cached startup read with zero launch network calls, `userChanges()` stream, friendly error mapping).
  - **`MockAuthRepository` & `_MockAccount` (`mock_auth_repository.dart`):** Offline emulator/dev backend persisting accounts in `SharedPreferences` and session in `SessionStorage`, accepting OTP `'123456'` with resend cooldown for both Email and SMS.
- **`PostLoginHandoff` (`auth_providers.dart`):** Runs immediately after sign-in/registration: migrates guest notes (`migrateGuestNotesToUser`), calls `ProfileRepository.ensureProfile()`, runs `SyncService.syncNow()`, and returns `intendedRoute` (or `/bible`).
- **Auth Screens:**
  - **`LoginScreen` (`login_screen.dart`):** Sign-in form + `"Forgot Password?"`, `"Create Account"`, and `"Continue as Guest"`.
  - **`RegisterScreen` (`register_screen.dart`):** Channel selector (Email / SMS), display name, contact, password, and `"Continue as Guest"`.
  - **`ForgotPasswordScreen` (`forgot_password_screen.dart`):** Channel selector + email/phone input to trigger reset link or recovery OTP.
  - **`OtpScreenArgs` & `OtpVerificationScreen` (`otp_verification_screen.dart`):** Handles both 6-digit OTP entry (with 60s resend countdown & new password fields on reset) and Firebase email-link verification checks.

---

### 3.9 Module 6 — Profile & Note Code Settings (`lib/features/profile/`)

- **`UserProfile` (`profile_repository.dart`):** User profile model (`userId`, `displayName`, `bio`, `email`, `phone`, `initials`).
- **`ProfileRepository`, `MockProfileRepository`, `FirebaseProfileRepository` (`profile_repository.dart`):**
  - Manages `ensureProfile()` and `updateProfile()`.
  - `FirebaseProfileRepository` enforces strict PII isolation by writing private data to `users/{uid}`, non-PII searchable data (`displayName`, `displayNameLower`, `bio`) to `public_profiles/{uid}`, and SHA-256 email hash mappings (`hashEmailForLookup`) to `email_lookups/{emailHash}`.
- **`ProfileScreen` (`profile_screen.dart`):** Displays user header, Display Name / Bio editor, `Cloud Sync` card, `My Note Codes` list with `Public`/`Private` switch + Copy/Share/Delete actions, `Reset Password`, and `Sign Out` (with optional `"Clear synced notes from this device"` checkbox).

---

### 3.10 Module 7 — Note Share Codes & Social Hub (`lib/features/share_codes/`)

- **Models (`share_code_models.dart`):**
  - **`SharedNoteItem`:** Single note snapshot (`title`, `body`, `category`, `anchors`) inside a share pack.
  - **`ShareCodeSummary`:** Metadata for a generated pack (`code`, `ownerId`, `title`, `isPublic`, `noteCount`, `createdAt`, `noteIds`, `legacyContentSignatures`) with `containsNote()` enforcing 1 share code per note.
  - **`SharedPackPreview`:** Pack summary + full list of `SharedNoteItem`s returned before import.
- **Repository (`share_code_repository.dart`):**
  - **`ShareCodeException`:** Friendly error for invalid/duplicate/unauthorized codes.
  - **`ShareCodeRepository`:** Abstract interface (`generateCode`, `listMyCodes`, `listPublicCodesByOwner`, `updateVisibility`, `deleteCode`, `previewCode`, `importCode`).
  - **`MockShareCodeRepository` & `FirebaseShareCodeRepository`:** Generate unique `KJV-XXXX-XX` codes, block duplicate share codes for already-shared notes, enforce Rule 5 (`listPublicCodesByOwner` queries `isPublic == true` only), and import packs into `AppDatabase` with all verse links intact.
- **Screens:**
  - **`SocialHubScreen` & `_ShareCodesTab` (`social_hub_screen.dart`):** 3-tab hub (`Chats | Friends | Codes`) with live unread chat and incoming friend request badges.
  - **`ShareNotesScreen` (`share_notes_screen.dart`):** Select unshared notes (already-shared notes show `"View Code"`), pick Public/Private, generate code, and copy/share via `share_plus`.
  - **`ImportCodeScreen` (`import_code_screen.dart`):** Look up any `KJV-XXXX-XX` code, preview its notes and verse chips, and import them locally for offline reading.

---

### 3.11 Module 8 — Friends System (`lib/features/friends/`)

- **Models (`friends_models.dart`):**
  - **`PublicProfile`:** Non-PII public reader card (`uid`, `displayName`, `bio`, `initials`).
  - **`FriendshipStatus`:** Enum (`pending`, `accepted`, `blocked`) with wire-value serialization.
  - **`FriendshipRecord`:** Pair relationship keyed by deterministic `minUid_maxUid` (`pairId`, `participants`, `requesterId`, `addresseeId`, `status`, `blockedBy`, timestamps) with helpers `otherUserId()`, `isIncomingFor()`, `isOutgoingFor()`, `isBlockedByMe()`, `isBlockedByOther()`.
  - **`FriendEntry`:** Pairs a `FriendshipRecord` with the other reader's `PublicProfile`.
- **Repository (`friends_repository.dart`):**
  - **`FriendsException`**, **`FriendsRepository`**, **`MockFriendsRepository`**, **`FirebaseFriendsRepository`:**
  - Streams live relationships (`watchRelationships`), searches users by `displayNameLower` prefix or exact SHA-256 email hash (`searchUsers`), fetches `getPublicProfile()`, and runs state-machine actions (`sendFriendRequest`, `acceptFriendRequest`, `removeOrDeclineFriendship`, `blockUser`, `unblockUser`).
- **Screens:**
  - **`FriendsTab` (`friends_tab.dart`):** Friend search bar, Incoming Requests (Accept/Decline), Sent Requests (Cancel), My Friends list (profile tap + quick DM button), and collapsible Blocked list.
  - **`FriendProfileScreen` (`friend_profile_screen.dart`):** Displays a reader's public profile, friendship/block controls, DM shortcut, and their `Public` note codes with one-tap `Preview` and `Import`.

---

### 3.12 Module 9 — Real-Time Chat (`lib/features/chat/`)

- **Models (`chat_models.dart`):**
  - **`ConversationType`** (`dm`, `group`) and **`ChatMessageType`** (`text`, `verse`, `shareCode`, `system`).
  - **`ChatConversation`:** Represents a 1-on-1 DM (`dm_{minUid_maxUid}`) or Group Chat (`gc_{uuid}`) with `memberIds`, `memberNames`, last-message preview, and per-user `lastReadAt` map. Includes `displayTitleFor()`, `hasUnreadFor()`, and `isMessageSeenByOther()`.
  - **`ChatMessage`:** Append-only chat message (`id`, `conversationId`, `senderId`, `senderName`, `type`, `text`, optional `verseAnchor`, optional `shareCode`/`shareCodeTitle`/`shareCodeNoteCount`, `createdAt`, `isPending`).
- **Repository (`chat_repository.dart`):**
  - **`ChatException`**, **`ChatRepository`**, **`MockChatRepository`**, **`FirebaseChatRepository`:**
  - Streams real-time conversations & messages (`watchConversations`, `watchConversation`, `watchMessages`), opens deduplicated DMs (`openOrCreateDm`, requires accepted friendship), creates/manages groups (`createGroupChat`, `addGroupMembers`, `renameGroup`, `leaveGroup`), sends text/verse/share-code messages atomically with conversation preview updates, and updates read receipts (`markConversationRead`).
- **Screens:**
  - **`ChatsTab` (`chats_tab.dart`):** Real-time inbox with unread dot & bolding, `"New DM"` friend picker sheet, and `"New Group"` button.
  - **`CreateGroupChatScreen` (`create_group_chat_screen.dart`):** Group name input + multi-select checklist of accepted friends.
  - **`ChatRoomScreen` (`chat_room_screen.dart`):** Live reversed message stream with Sent/Delivered/Seen status, `+` attachment picker for clickable KJV Verse cards (loads offline KJV snippet and jumps to Reader on tap) and clickable Note Share Code cards (opens `ImportCodeScreen`), plus Group Info sheet (participants, add friends, rename, leave).

---

## Part 4: Feature Update Log

*Whenever a new feature or change is made to the system, record a short summary here.*

- **2026-11-21 (Phase 1 — Offline Core):** Built KJV SQLite + FTS5 asset (`kjv.db`), Module 1 (`BibleReaderScreen`), Module 2 (`SearchScreen` + `ScripturePickerSheet`), and Module 3 offline (`NotesScreen` + `NoteEditorScreen`).
- **2026-11-21 (Phase 2 — Firebase Cloud, Auth Gate & Share Codes):** Added Module 4 (`ConnectivityBanner` + `auth_gate.dart` + `SyncService`), Module 5 (Firebase Email Auth + Mock Email/SMS OTP `'123456'`), Module 6 (`ProfileScreen`), Module 7 (`ShareNotesScreen` + `ImportCodeScreen`), and inline `@` verse mentions.
- **2026-11-21 (Phase 3 — Friends & Real-Time Chat):** Added Module 8 (`FriendsTab` + `FriendProfileScreen` with SHA-256 email lookup and Public-only code browsing) and Module 9 (`ChatsTab`, `CreateGroupChatScreen`, `ChatRoomScreen` with in-chat Verse & Share Code cards).
- **2026-11-22 (v2 UX & Data Integrity):** Enforced 1 share code per note (`noteIds` in `firestore.rules`), upgraded `@` mentions to 3-step bottom suggestions (`Book → Chapter → Verse`), added draft auto-save on exit, Undo/Redo, and offline `VerseBookmarks` bidirectionally linked to Notes.
- **2026-11-29 (v3 Connected Verses, Auto-Attach, Multi-Select & Minimalist 3+1 UI):**
  - Allowed connected verse ranges (e.g. `Proverbs 13:1-4`) across `@` suggestions, the range picker (`ScripturePickerSheet`), and the Reader verse action sheet (`Connected verses` `-`/`+` stepper).
  - Added automatic attachment of verses written directly inside the note Title or Body text boxes (`VerseMentionParser.extractAnchorsFromText`).
  - Added `isPinned` to `Notes` (`AppDatabase` v5 + `firestore.rules`) and long-press multi-select in `NotesScreen` with a bottom `Pin | Move | Delete` action bar.
  - Redesigned `NotesScreen` and `NoteEditorScreen` with a spacious borderless minimalist layout and unified the entire app around a 3 Main + 1 Sub color palette (`AppColors` in `lib/core/theme/app_theme.dart`).
  - Built and uploaded `KJV-Bible-App-v3.apk` (`version: 3.0.0+3`, 65.0 MB, Drive ID `1NJ9ZMkMKKSaQODGZMdTIgR-8YzGiUvIS`) to the `KJV Bible App` Google Drive folder (`1O0Vheaqf0g8nZK55aAl0N77oBdp6_90U`).
- **2026-12-02 (v4 Rebrand — The EBible):** Renamed the app to **The EBible** (Android label, iOS display name, `MaterialApp.title`, web manifest) and replaced the launcher icon with the "Cross Cover" design in the app's 3+1 palette (`assets/icon/`, generated via `flutter_launcher_icons`, Android adaptive icon on `#E8F1FD`). Built `The-EBible-v4.apk` (`version: 4.0.0+4`). Added the chat-to-chat `handoff` skill in `.claude/skills/handoff/`.
- **2026-12-06 (EBible Suggestions Pack — Tagalog, Multi-Select Verses, Plain-Text Suggestions, Auto-Sync, Responsive UI & Full-Bleed Icon):**
  - **Full-Bleed Icon & Name `EBible`:** Removed all whitespace around the launcher icon (full-bleed `#124696` spine + `#1E6CE0` cover + `#D8B27A` amber cross across Android adaptive/legacy, iOS, and Web; removed `16%` adaptive inset in `ic_launcher.xml`) and renamed display labels everywhere to **EBible**.
  - **Offline Tagalog Bible (`Ang Dating Biblia 1905`):** Built bundled `assets/db/tagalog.db` (66 books, 31,102 verses, Unicode FTS5) via `scripts/build_tagalog_db.py`, added `BibleTranslation` + `activeBibleDatabaseProvider`, one-tap `KJV`/`TAG` switcher in Reader/Search AppBars and Display Settings, and bilingual English/Tagalog book aliases.
  - **Concise Prev/Next & Responsive UI:** Replaced full-width footer with a slim floating `Prev | Ch / Total | Next` capsule in `BibleReaderScreen`; added `lib/core/theme/responsive.dart` (`ResponsiveLayout`, `AdaptiveContent`), clamped system text scaling (`0.85..1.35`), dynamic `LayoutBuilder` grids, and compact AppBar actions verified overflow-free from `320×568` phones up to `800×1280` tablets.
  - **Plain-Text Verse Suggestions Without `@`:** Added `VerseMentionParser.detectActiveMentionOrPlainText` (up to 3 guided `Book → Chapter → Verse` suggestions without requiring `@`, plus dismiss `×` button) in `NoteEditorScreen`.
  - **Bible Verse Multi-Select:** Added long-press multi-select in `BibleReaderScreen` (`_VerseSelectionBottomBar` + single-verse sheet upgrades) with **Add Note**, **Link to Note** (`AppDatabase.appendAnchorsToNote` + searchable note picker sheet), **Copy Link** (copies strictly e.g. `Proverbs 3:1` or `Proverbs 3:1-4`), and **Copy Text**.
  - **Automatic Note Ownership & Cloud Upload:** Fixed `NoteEditorScreen` to stamp `ownerId` from the active `AuthSession`, added `SyncService.scheduleSync()` + `SyncService.syncNow()` auto-migration (`migrateGuestNotesToUser` + `enqueueUnsyncedNotesForUser`), startup background sync in `KjvBibleApp`, account-scoped note queries, and a sync status button in `NotesScreen`.
  - **Release APK (`version: 5.0.0+5`):** Built and uploaded `Ebible v5.apk` (68.8 MB, Drive ID `1tJC9UPXJ3ztBlJv75T_E8QtODA5RGc3K`) to the `KJV Bible App` Google Drive folder (`1O0Vheaqf0g8nZK55aAl0N77oBdp6_90U`).
- **2026-12-29 (iOS Firebase Config, Unsigned IPA Cloud Build & Multi-Viewport Responsive Polish):**
  - Registered iOS app `EBible iOS` (`1:1001729803691:ios:ef0493551a2f991fc3beee`, bundle ID `com.example.bibleApp`) in Firebase `kjv-bible-app-vitech`, downloaded `ios/Runner/GoogleService-Info.plist`, and added `DefaultFirebaseOptions.ios` in `lib/firebase_options.dart`.
  - Added `.github/workflows/build_ios.yml` (`macos-latest`) to build `EBible-unsigned.ipa` (`flutter build ios --release --no-codesign`) as a GitHub Actions artifact for Google Drive / sideloading distribution.
  - Hardened responsive layout across `320×568 @ 1.35x text`, `667×375` landscape, `390×844` phone, and `1024×1366` tablet (`AdaptiveContent` `heightFactor: 1.0`, `Wrap` chapter header & note meta row, compact Reader/Editor AppBar actions, scaled `_ChapterFooterBar` capsule, and `AdaptiveContent` across Auth/Share/Import/Friend/Chat screens).
  - **Release APK (`version: 6.0.0+6`):** Built and uploaded `Ebible v6.apk` (68.8 MB, Drive ID `1HxS2H3zavT1FIDM8Fs6KSKS_fSPOWReT`) to the `KJV Bible App` Google Drive folder (`1O0Vheaqf0g8nZK55aAl0N77oBdp6_90U`) and tagged `v6.0.0` to trigger the GitHub Actions iOS `.ipa` build.
- **2026-12-30 (Verse of the Day & Reading Plans):**
  - Added **Verse of the Day** (`lib/features/verse_of_the_day/`): 565-entry curated daily rotating pool resolved 100% offline in both KJV & Tagalog, displayed as a minimalist collapsible card at the top of `BibleReaderScreen` (`Read`, `Save` bookmark, `Note`, and `Card` share-card preview with 4 3+1 themes and 7-day history) plus a toggle in Reader Display Settings.
  - Added **Reading Plans** (`lib/features/reading_plans/`, Drift `schemaVersion = 6`): 6 popular offline templates (*Peace & Trust* 7d, *Faith & Prayer* 7d, *The Gospels in 30 Days*, *Psalms & Proverbs* 30d, *New Testament in 90 Days*, *Chronological Bible 1 Year*) plus a **Custom Reading Plan Builder** (`Auto-Schedule` from selected books/days and `Day-by-Day` manual editor), streak tracking, catch-up helper, and Reader quick-complete session banner.
  - **Release APK (`version: 7.0.0+7`):** Built and uploaded `Ebible v7.apk` (69.8 MB, Drive ID `1mEweV07MVwxoDC3FVlirsGQPM-ho7Cg_`) to the `KJV Bible App` Google Drive folder (`1O0Vheaqf0g8nZK55aAl0N77oBdp6_90U`) and tagged `v7.0.0`.
