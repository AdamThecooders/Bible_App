# KJV Bible App — Antigravity Project Rules

Master architectural specification: [docs/SYSTEM_SPECIFICATION.md](docs/SYSTEM_SPECIFICATION.md)  
User-friendly system architecture & code structure guide: [docs/SYSTEM_GUIDE.md](docs/SYSTEM_GUIDE.md) — **MUST be updated every time a new feature or structural change is made.**  
Always read `docs/SYSTEM_SPECIFICATION.md` before planning or implementing any feature module.  
Current progress and next steps: [docs/PROGRESS.md](docs/PROGRESS.md). At the start of a new session use the `handoff` skill; at the end of a session (or before moving to a new chat) use it again to update `docs/PROGRESS.md` (including its Session Handoff section) and `docs/SYSTEM_GUIDE.md`. The skill lives in `.claude/skills/handoff/` (Claude Code) and `.agents/skills/handoff/` (Antigravity); keep both copies identical.

## Non-Negotiable System Rules

1. **Never Gate Launch:** The app MUST open directly into the KJV Bible Reader (Module 1). Never place a mandatory login screen at startup.
2. **Respect Mode Boundaries:** Modules 1, 2, and local Module 3 MUST run 100% offline with zero network calls. Online modules (5–9) must gracefully handle offline states and unauthenticated guest taps via Module 4 (Connectivity & Auth Gate Manager).
3. **Dual-Channel OTP Coverage:** Authentication (Module 5) must explicitly support both Email OTP and SMS OTP across Registration and Forgot Password flows, built behind an abstract `AuthRepository` with a toggleable emulator dev mock fallback (accepting `'123456'`).
4. **Preserve Verse Links Everywhere:** Every note (personal or imported via Share Code) must store structured Book/Chapter/Verse anchors (`{bookId, bookName, chapter, verseStart, verseEnd}`) so tapping any link jumps straight into Module 1 and scrolls/highlights the passage—even offline.
5. **Enforce Public/Private Privacy:** Private note codes must never appear in a friend's public profile listing; only codes marked `Public` are browsable in Module 8.
6. **Build One Phase at a Time:** Plan before generating code for each phase (Phase 1: Modules 1–3; Phase 2: Modules 4–7; Phase 3: Modules 8–9), run `flutter analyze` and tests after edits, and validate the phase's Android Emulator checklist before moving to the next phase.

## Architecture & Engineering Guardrails

- **Feature-First Structure:** Organize code under `lib/core/` (`database/`, `connectivity/`, `routing/`, `verse_link/`, `theme/`) and `lib/features/` (`bible_reader/`, `search/`, `notes/`, `auth/`, `profile/`, `share_codes/`, `friends/`, `chat/`).
- **Offline Sync-Safe Notes:** Use client-generated UUID v4 primary keys, nullable `owner_id`, UTC `updated_at`, `is_deleted`, and `sync_status` + `pending_sync_queue`. On first login, migrate guest notes (`WHERE owner_id IS NULL`) to the authenticated user ID.
- **Storage Split:**
  - Bundled read-only 66-book KJV SQLite + FTS5 database in `assets/db/kjv.db` (copied to local app storage on first launch).
  - Local read/write SQLite DB for Notes, Verse Anchors, Imported Notes, and Sync Queue.
  - `flutter_secure_storage` for auth session tokens; `shared_preferences` for reader settings (`fontSize`, `theme`, last-read passage).
