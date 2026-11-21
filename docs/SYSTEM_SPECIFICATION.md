# System Specification & AI Agent Reference Document

**Project:** KJV Bible Mobile Application  
**Subtitle:** Organized Objectives, Offline/Online Module Architecture, Auth Gate Flow & Phased Implementation Blueprint for Antigravity (VS Code + Flutter + Android Emulator)

| Attribute | Value |
| :--- | :--- |
| **Target Stack** | Flutter (Dart) • Material 3 • Android Emulator |
| **Entry Behavior** | Guest-First Direct Launch (No Login Wall) |
| **IDE / Agent** | VS Code + Antigravity Agent |
| **Operating Modes** | Offline-First + Just-in-Time Online Auth Gate |
| **Auth Channels** | Email OTP & SMS OTP (Register / Forgot) |
| **Bible Content** | Complete Public-Domain English KJV (66 Books) |
| **Document Role** | Master Reference for System Planning & Build |
| **Version / Date** | Version 1.0 • November 2026 |

---

## 01 Executive Overview & Core Architectural Principles

This document consolidates the functional objectives and modular system architecture for the King James Version (KJV) Bible mobile application. It is structured specifically as an actionable reference for Antigravity in VS Code so the agent can generate clean, decoupled Flutter code and verify every milestone on an Android emulator without conflating offline storage with cloud dependencies.

- **Direct Guest-First Launch:** The application opens immediately into the KJV Bible Reader with zero login wall. Users can read Scripture, search exact words or phrases, and create local verse-linked notes right away.
- **Just-in-Time Authentication Gate:** Authentication (Registration, Login, and Forgot Password via Email OTP or SMS OTP) is triggered only when a guest user actively taps an Online-only feature such as Cloud Sync, Note Code Sharing, Profile Settings, Friends, or Chat.
- **Strict Offline-First Resilience:** The complete 66-book KJV text, full-text search index, personal notes, and previously imported shared notes live locally in SQLite so the core study experience works reliably with zero internet connection.
- **Reusable Verse-Redirect Engine:** Both personal notes and imported shared notes store structured passage anchors (`book_id`, `chapter`, `verse`). Tapping any embedded verse reference routes directly into the KJV Bible Reader and scrolls to highlight the exact verse.

---

## 02 Project Objectives (Key Features)

The project encompasses nine core objectives organized into three functional tiers. This grouping establishes clear boundaries between always-available local features, hybrid offline-to-online note synchronization, and connected social features.

| Tier | Objective | Operating Mode | Functional Scope & Acceptance Target |
| :--- | :--- | :--- | :--- |
| **Tier 1: Core Reader** | **1. Authentic KJV Bible** | Offline (Direct Launch) | Bundle the complete, authentic English King James Version (66 books, Old & New Testament) directly inside app assets for instant offline reading. |
| **Tier 1: Core Reader** | **2. Sorting & Search** | Offline | Provide a structured Book → Chapter → Verse selector/sorter and instant search by exact word, exact phrase, or reference (book, chapter, verse). |
| **Tier 1: Core Reader** | **3. Smart Notes System** | Hybrid (Offline + Online) | Allow note-taking both offline and online with attachable Book, Chapter, or Verse tags; clicking any reference redirects straight to that passage in the Reader. |
| **Tier 2: Hybrid & Auth** | **4. Offline / Online Mode** | Hybrid (System-Wide) | Launch directly into the app in offline/guest mode; detect connectivity and cleanly unlock cloud, sharing, and social features when connected. |
| **Tier 2: Hybrid & Auth** | **5. Auth & Dual-Channel OTP** | Online (Just-in-Time) | Require login only when accessing online features. Support Register, Login, and Forgot Password using both Email OTP and SMS OTP verification. |
| **Tier 2: Hybrid & Auth** | **6. Note Sharing Codes** | Online (Offline after import) | Generate shareable codes for notes/collections; importing a code inherits the notes locally with all clickable verse redirects preserved. |
| **Tier 2: Hybrid & Auth** | **7. Account & Code Settings** | Online | Manage user profile details (display name, avatar, email/phone) and track generated note codes with individual Public / Private visibility controls. |
| **Tier 3: Social** | **8. Friends System** | Online | Search and add friends, manage friend requests, view friend profiles, and browse/import any note codes a friend has set to Public. |
| **Tier 3: Social** | **9. Real-Time Chat System** | Online | Support 1-on-1 direct messaging (DM) and multi-member Group Chats (GC) among friends for Bible study collaboration. |

---

## 03 System Module Architecture (By Operating Mode)

Each objective maps to a dedicated Flutter feature module under `lib/features/`. Modules are grouped by connectivity dependency so Antigravity maintains clean separation of concerns and ensures Offline screens never crash when the Android emulator is in Airplane Mode.

### Group A — Offline Mode Modules `[DIRECT LAUNCH • NO LOGIN REQUIRED]`

#### MODULE 1: KJV BIBLE READER (DEFAULT LAUNCH SCREEN) | OFFLINE MODE
**Purpose:** Serves as the immediate entry point on app launch, rendering the complete, authentic English King James Version (66 books, Old & New Testament) directly from local storage.
- **Complete KJV Corpus:** All 66 canonical books (39 Old Testament, 27 New Testament) bundled as a verified public-domain local SQLite database inside Flutter assets.
- **Reader UX Controls:** Clean chapter-by-chapter reading layout, light/dark reading theme, adjustable font size, and smooth chapter navigation (Previous / Next).
- **Verse Redirect Target:** Accepts structured navigation payloads (`bookId`, `chapter`, `verse`) from Search or Notes, scrolls directly to the target verse, and briefly highlights it.
- **Zero-Barrier Launch:** Opens directly to the last-read passage (or Genesis 1 / John 1 on first install) without presenting a login screen.
- **Storage & Technical Anchor:** Read-only bundled SQLite database copied to app documents directory on first run; reading preferences stored in `shared_preferences`.

#### MODULE 2: NAVIGATION, SORTING & SEARCH | OFFLINE MODE
**Purpose:** Delivers instant offline passage lookup, hierarchical book/chapter/verse sorting, and accurate text search with zero network latency.
- **Structured Selector & Sorter:** Interactive Book → Chapter → Verse picker with Testament filters (All / Old Testament / New Testament) and alphabetical or canonical sorting.
- **Unified Search Bar:** Supports exact single-word queries, exact phrase matching (quoted or consecutive tokens), and direct reference parsing (e.g., `'John 3:16'`, `'Psalm 23'`, `'Romans 8:28'`).
- **Instant Result Redirect:** Displays matching snippets with book/chapter/verse labels; tapping any result opens Module 1 directly at that verse.
- **Storage & Technical Anchor:** SQLite FTS5 (Full-Text Search) virtual table indexed over the bundled KJV verses table for sub-50ms offline search.

---

### Group B — Hybrid Modules `[WORKS OFFLINE AS GUEST • SYNCS ONLINE AFTER LOGIN]`

#### MODULE 3: SMART NOTES & VERSE-LINK ENGINE | HYBRID (OFFLINE + ONLINE)
**Purpose:** Enables full Bible study note-taking both offline and online, with interactive Scripture links that jump directly into the Bible Reader.
- **Offline & Guest CRUD:** Create, view, edit, categorize, and delete notes at any time without an internet connection or user account.
- **Clickable Verse Anchors:** Attach Book, Chapter, or Verse tags (and inline verse chips) to any note. Clicking any link redirects immediately to Module 1 at the linked passage.
- **Seamless Cloud Sync:** Once logged in and online, automatically binds existing guest notes to the user's account and syncs creations, edits, and deletions with the cloud.
- **Conflict & Deletion Safety:** Uses client-generated UUIDs, UTC `updated_at` timestamps, and `is_deleted` soft-delete flags so offline edits never collide during synchronization.
- **Storage & Technical Anchor:** Local SQLite (Drift or `sqflite`) with nullable `owner_id` for guest notes + cloud synchronization queue when authenticated.

#### MODULE 4: CONNECTIVITY & AUTH GATE MANAGER | HYBRID (SYSTEM CONTROLLER)
**Purpose:** Governs startup routing, real-time network monitoring, just-in-time login interception, and background note synchronization.
- **Guest-First Startup Router:** Routes directly into Module 1 on app start regardless of login or network state.
- **Network State Listener:** Monitors live connectivity via `connectivity_plus` and exposes a subtle Offline/Online indicator across the app shell.
- **Just-in-Time Auth Gate:** Intercepts taps on Online-only features (Share/Import Codes, Profile, Friends, Chat, Manual Sync): shows an offline notice if disconnected, or triggers Module 5 (Auth) if online and logged out, then resumes the intended destination automatically.
- **Background Sync Queue:** Queues offline note mutations locally and flushes them to the cloud automatically once both internet access and an active user session exist.
- **Storage & Technical Anchor:** `connectivity_plus` stream + local `pending_sync_queue` table + router guard / middleware.

---

### Group C — Online Mode Modules `[REQUIRES INTERNET + AUTHENTICATION]`

#### MODULE 5: AUTHENTICATION & DUAL-CHANNEL OTP SYSTEM | ONLINE MODE (JUST-IN-TIME)
**Purpose:** Handles user registration, login, and password recovery using both Email OTP and SMS OTP when a user accesses Online features.
- **Register (Sign Up):** Creates an account with display name, email address, and/or mobile number; verifies ownership via 6-digit Email OTP or SMS OTP with resend countdown timer.
- **Login & Non-Blocking Escape:** Supports standard login with credentials or OTP, while preserving a clear `'Back / Continue as Guest'` option so users are never locked out of the offline Bible.
- **Forgot Password / Recovery:** Allows users to choose Email OTP or SMS OTP to verify identity and securely reset their password.
- **Guest-to-User Migration:** Upon first successful login or sign-up, prompts or automatically attaches all local guest notes (`owner_id == null`) to the authenticated user ID and initiates sync.
- **Session Persistence:** Stores access/refresh tokens securely so returning users remain authenticated across restarts.
- **Storage & Technical Anchor:** `AuthRepository` abstraction (supporting Supabase Auth / Firebase Auth + mock emulator OTP mode) + `flutter_secure_storage`.

#### MODULE 6: ACCOUNT PROFILE & NOTE CODE SETTINGS | ONLINE MODE
**Purpose:** Centralizes user profile customization, linked contact methods, and privacy visibility management for generated note sharing codes.
- **Profile Management:** Edit display name, profile avatar/initials, bio, and manage verified email/phone credentials.
- **My Note Codes Dashboard:** Lists every share code the user has created, displaying title, note count, creation date, and quick copy/share actions.
- **Public / Private Visibility Toggle:** Each generated code carries an explicit Public or Private switch. Public codes appear on the user's profile for Friends to browse; Private codes require knowing the exact code string (or remain hidden from friend browsing).
- **Account Actions:** Manual sync trigger, change password, and clean Logout (optionally keeping or clearing local synced notes).
- **Storage & Technical Anchor:** Cloud `profiles` & `note_code_registry` tables + cached lightweight profile snapshot locally.

#### MODULE 7: NOTE SHARING & IMPORT CODE SYSTEM | ONLINE (OFFLINE AFTER IMPORT)
**Purpose:** Packages user study notes with intact verse links into compact share codes so other readers can import and inherit them seamlessly.
- **Generate Share Code:** Select one or more notes (or a folder/collection), choose Public or Private visibility, and generate a unique human-readable code (e.g., `KJV-7X92-AB`).
- **Import by Code:** Enter a valid code while online to preview and import the shared notes into an `'Imported Notes'` section (or personal library) inside the local SQLite database.
- **Preserved Verse Redirects:** Imported notes retain all original Book, Chapter, and Verse metadata so every clickable link jumps directly to Module 1—even after going offline.
- **Offline Post-Import Access:** Once imported, inherited notes are saved locally as an independent copy so the user can read them anytime without internet.
- **Storage & Technical Anchor:** Cloud `shared_note_packs` table (JSON/relational snapshot of notes + verse anchors) copied into local SQLite on import.

#### MODULE 8: FRIENDS SYSTEM | ONLINE MODE
**Purpose:** Builds a reader network where users can add friends and discover Public study note collections shared by people they trust.
- **User Discovery & Requests:** Search other registered users by username/display name or email, send friend requests, accept/decline incoming requests, and remove friends.
- **Friend Profile View:** View a friend's profile details and a filtered list of all note codes that friend has set to Public (Private codes are strictly excluded at the database/API rule level).
- **One-Tap Public Code Import:** Import any Public note code directly from a friend's profile into the user's local Notes library via Module 7.
- **Storage & Technical Anchor:** Cloud `friendships` table (`requester_id`, `addressee_id`, `status`: `pending`/`accepted`/`blocked`) with row-level visibility rules.

#### MODULE 9: CHAT SYSTEM (DIRECT MESSAGES & GROUP CHAT) | ONLINE MODE
**Purpose:** Provides real-time messaging for 1-on-1 fellowship and multi-member Group Chat (GC) Bible studies among friends.
- **Direct Messaging (DM):** Real-time 1-on-1 text chat between accepted friends with timestamps, read/delivery state, and persistent message history.
- **Group Chat (GC):** Create named Group Chats, invite multiple friends, view participant lists, add/leave members, and exchange real-time group messages.
- **In-Chat Study Sharing:** Optional quick-action button inside DM and GC to drop a clickable Note Share Code or Verse Reference directly into the conversation.
- **Storage & Technical Anchor:** Cloud `conversations`, `conversation_members`, and `messages` tables backed by real-time subscriptions/streams.

---

## 04 Access Control Matrix & Just-in-Time Auth Gate Flow

The matrix below defines exact module behavior across all three application states so Antigravity implements consistent guards, banners, and data-persistence rules across every screen.

| Module | Offline (Guest) | Online (Guest) | Online (Logged In) | Primary Storage |
| :--- | :--- | :--- | :--- | :--- |
| **1. KJV Bible Reader** | Full access (Launch screen) | Full access (Launch screen) | Full access (Launch screen) | Bundled SQLite (read-only) |
| **2. Sorting & Search** | Full access | Full access | Full access | Bundled SQLite + FTS5 |
| **3. Smart Notes** | Full local CRUD + verse redirects | Full local CRUD + verse redirects | Full CRUD + cloud sync | Local SQLite → Cloud Sync |
| **4. Connectivity & Auth Gate** | Active (blocks online actions w/ banner) | Active (triggers login gate) | Active (syncs pending queue) | Local queue + Network listener |
| **5. Auth & OTP (Email/SMS)** | Disabled (offline notice) | Triggered on online action | Active session / Logout | Cloud Auth + Secure Storage |
| **6. Account & Code Settings** | Locked (offline notice) | Prompts Login (Module 5) | Full profile & Public/Private toggle | Cloud DB + Cached summary |
| **7. Share & Import Codes** | Read already-imported notes | Prompts Login (Module 5) | Generate & import new codes | Cloud DB → Local SQLite |
| **8. Friends System** | Locked (offline notice) | Prompts Login (Module 5) | Add friends, view & import Public codes | Cloud DB (RLS / rules) |
| **9. Chat (DM & GC)** | Locked (offline notice) | Prompts Login (Module 5) | Real-time 1-on-1 DM & Group Chat | Cloud Realtime DB |

### JUST-IN-TIME AUTH GATE EXECUTION FLOW (REQUIRED ROUTING BEHAVIOR)
1. **Step 1 — App Launch:** Always bypass authentication and open directly into Module 1 (KJV Bible Reader). Bottom navigation exposes Bible, Search, Notes, and Online/Social tabs (Friends, Chat, Profile).
2. **Step 2 — Offline Tap on Online Tab/Action:** If `connectivity_plus` reports no internet, display a non-blocking modal or inline offline banner (`'Connect to the internet to access Friends, Chat, and Note Sharing. Your Bible and local Notes remain fully available.'`). Never crash or show a blank spinner.
3. **Step 3 — Online Tap While Guest:** If connected to the internet and no active session exists, save the requested route (`intendedRoute`), open Module 5 (Login / Register / Forgot Password via Email or SMS OTP), and offer a clear `'Continue as Guest'` dismiss button.
4. **Step 4 — Post-Login Handoff:** Once OTP/login succeeds, migrate all local guest notes (where `owner_id IS NULL`) to the authenticated user ID, trigger background sync, and redirect automatically to `intendedRoute`.

---

## 05 Recommended Flutter Architecture & Technical Guardrails

### 5.1 Feature-First Folder Structure (Flutter)

Scaffold a clean feature-first architecture so offline core code stays isolated from cloud repositories:

```text
lib/
├── main.dart                          # Direct launch into AppShell -> BibleReaderScreen
├── core/
│   ├── database/                      # Bundled KJV SQLite loader + Local Notes DB (Drift/sqflite)
│   ├── connectivity/                  # Network status provider + Offline/Online banner
│   ├── routing/                       # GoRouter / Navigator + Just-in-Time Auth Gate guard
│   ├── verse_link/                    # Shared VerseAnchor model & Reader redirect helper
│   └── theme/                         # Material 3 Light/Dark themes & Bible typography
└── features/
    ├── bible_reader/                  # Module 1: KJV Reader & verse highlight/scroll
    ├── search/                        # Module 2: Book/Chapter/Verse picker + FTS5 search
    ├── notes/                         # Module 3: Offline/Online Smart Notes + sync queue
    ├── auth/                          # Module 5: Register, Login, Forgot Password (Email & SMS OTP)
    ├── profile/                       # Module 6: Profile editor + My Note Codes (Public/Private)
    ├── share_codes/                   # Module 7: Generate & Import note sharing codes
    ├── friends/                       # Module 8: Friend requests, directory & Public code browser
    └── chat/                          # Module 9: Real-time 1-on-1 DM & Group Chat (GC)
```

### 5.2 Core Data & Sync Engineering Guardrails

| Area | Implementation Rule for Antigravity | Why It Matters |
| :--- | :--- | :--- |
| **KJV Bible Asset** | Bundle a verified public-domain English KJV SQLite DB (`kjv.db`) in `assets/db/` and copy to local app storage on first launch. | Guarantees 100% authentic KJV text and instant offline loading without external Bible API limits. |
| **Verse Anchor Schema** | Store references cleanly as `{bookId, bookName, chapter, verseStart, verseEnd}` in a child table or structured JSON column. | Allows reliable clickable redirects from both personal and imported notes without fragile regex parsing. |
| **Offline Sync-Safe IDs** | Generate client-side UUID v4 primary keys for all notes; include `owner_id` (nullable), `updated_at` (UTC), `is_deleted`, and `sync_status`. | Prevents ID collisions when offline guest notes are later synced to the cloud after login. |
| **Guest Migration** | On first login in Module 5, run: `UPDATE notes SET owner_id = :uid, sync_status = 'pending' WHERE owner_id IS NULL`. | Ensures users never lose notes taken while browsing offline as a guest. |
| **Dual-Channel OTP** | Abstract Email & SMS OTP behind `AuthRepository`. Support Supabase (`signInWithOtp` / `verifyOTP` + Send SMS Auth Hook) or Firebase Auth (test phone numbers). | Decouples UI from SMS vendor credentials and avoids blocked SMS verification during emulator builds. |
| **Emulator Dev Mode** | Provide a toggleable `MockAuthRepository` accepting OTP `'123456'` during local Android emulator testing before plugging in live SMS credits. | Enables rapid end-to-end verification of Register, Login, and Forgot Password flows on any emulator. |
| **Local Credentials** | Store session tokens in `flutter_secure_storage`; store UI preferences (font size, theme, last-read chapter) in `shared_preferences`. | Follows Android security best practices while keeping startup settings fast. |

---

## 06 Phased Implementation Roadmap (`/plan` Blueprint)

Implement the application sequentially across three phases. Complete each phase's Android Emulator verification checklist before advancing to the next phase.

| Phase & Scope | Modules Included | Key Deliverables | Android Emulator Verification Tests |
| :--- | :--- | :--- | :--- |
| **Phase 1: Offline Core Foundation** | Module 1 (KJV Reader)<br>Module 2 (Sorting & Search)<br>Module 3 (Local Notes) | • App launches directly into KJV Reader<br>• Bundled KJV SQLite + FTS5 index<br>• Book/Chapter/Verse picker & search<br>• Local CRUD Notes with clickable verse redirects | 1. Turn ON Airplane Mode.<br>2. Cold-start app → verify direct launch to KJV Reader.<br>3. Search exact word, exact phrase, and `'John 3:16'`.<br>4. Create a note linked to Psalm 23:1, tap link → verify Reader scrolls & highlights Psalm 23:1. |
| **Phase 2: Connectivity, Auth Gate, Profile & Codes** | Module 4 (Connectivity & Gate)<br>Module 5 (Auth & Email/SMS OTP)<br>Module 6 (Profile & Code Settings)<br>Module 7 (Share & Import Codes) | • Offline/Online listener & banners<br>• Just-in-Time Auth Gate on online tabs<br>• Register, Login & Forgot Password (Email + SMS OTP)<br>• Guest-to-User note migration & cloud sync<br>• Generate/Import codes + Public/Private toggles | 1. Tap Profile/Friends while Offline → verify offline banner (no crash).<br>2. Reconnect → tap Share Code as Guest → verify Auth Gate triggers.<br>3. Complete Register + OTP & Forgot Password OTP flow.<br>4. Confirm guest notes migrated to user account.<br>5. Generate code, import on Account B, go Offline → verify imported verse links still redirect. |
| **Phase 3: Social Graph & Real-Time Chat** | Module 8 (Friends System)<br>Module 9 (DM & Group Chat) | • Search users & manage friend requests<br>• Friend profile showing Public codes only<br>• One-tap import of friend's Public codes<br>• Real-time 1-on-1 DM & multi-user Group Chat (GC) | 1. Log in on two emulators/accounts (User A & User B).<br>2. Send & accept friend request.<br>3. Set Code 1 = Public and Code 2 = Private on User A → confirm User B sees only Code 1 and can import it.<br>4. Exchange real-time DM messages.<br>5. Create a GC with 3 users → verify live group messaging. |

---

## 07 Antigravity Reference Directives (Quick Rules for `AGENTS.md`)

Enforce the following non-negotiable rules throughout code generation:

1. **Rule 1 — Never Gate Launch:** The app MUST open directly into the KJV Bible Reader. Never place a mandatory login screen at startup.
2. **Rule 2 — Respect Mode Boundaries:** Modules 1, 2, and local Module 3 MUST run 100% offline with zero network calls. Online modules (5–9) must gracefully handle offline states and unauthenticated guest taps via Module 4.
3. **Rule 3 — Dual-Channel OTP Coverage:** Authentication (Module 5) must explicitly support both Email OTP and SMS OTP across Registration and Forgot Password flows, built behind an abstract `AuthRepository` with a mock emulator fallback.
4. **Rule 4 — Preserve Verse Links Everywhere:** Every note (personal or imported via Share Code) must store structured Book/Chapter/Verse anchors so tapping any link jumps straight into Module 1 and highlights the passage.
5. **Rule 5 — Enforce Public/Private Privacy:** Private note codes must never appear in a friend's public profile listing; only codes marked Public are browsable in Module 8.
6. **Rule 6 — Build One Phase at a Time:** Plan before generating code for each phase, run `flutter analyze`, and validate the phase's Android Emulator checklist before moving to the next phase.
