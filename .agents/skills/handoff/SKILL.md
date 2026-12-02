---
name: handoff
description: Transfers a KJV Bible App work session from one chat to another through docs/PROGRESS.md. Use at the START of a new chat ("continue development", "resume", "where are we", "use the handoff skill") to load progress and resume at the right step, and at the END of a chat or when moving to a new one ("handoff", "save progress", "update progress", "transfer this chat", "new chat", context getting long) to write down everything the next chat needs, including unfinished work from this conversation.
---

# KJV Bible App — Handoff Skill

A new chat has no memory of the old one. Everything the next chat needs must be in the repo:
`docs/PROGRESS.md` (state, decisions, next steps, **Session Handoff** section) and `docs/SYSTEM_GUIDE.md` (architecture and code guide).

## Mode A — Resume (start of a new chat)

1. Read, in order:
   - `AGENTS.md` (non-negotiable rules; usually auto-loaded)
   - `docs/PROGRESS.md`, **starting with the "Session Handoff" section** (what the last chat was in the middle of)
   - `docs/SYSTEM_GUIDE.md` (where code lives; read the parts relevant to the next task)
   - `docs/SYSTEM_SPECIFICATION.md` only when planning a new feature or checking a spec rule
2. Check the recorded state against the repo; do not trust it blindly:
   - `git status` and `git log -n 10 --format="%h %ad %s" --date=short`
   - Compare `version:` in `pubspec.yaml` with the latest version in PROGRESS.md
   - If the handoff lists uncommitted or half-done files, open them and confirm their state
   - Run `flutter analyze` and `flutter test` (see Environment notes) when about to change code, or when the handoff says the last chat ended mid-change
3. Report to the user in a few lines: current version/phase, what the last chat was doing, anything unfinished or waiting on the user, and the proposed next step. Ask before starting work that the user has not already approved.
4. Do not re-ask decisions recorded under "Key Decisions" or "Session Handoff → User preferences".
5. Per AGENTS.md rule 6: plan before coding, one phase at a time, run `flutter analyze` + tests after edits.

## Mode B — Save (end of a chat, or before moving to a new one)

1. Gather facts first:
   - `git status --short` and `git diff --stat` (uncommitted work)
   - What the user asked for in this chat, what got done, what is half-done, what is waiting on the user
   - Latest `flutter analyze` / `flutter test` results (run them if code changed and they were not run after the last edit)
2. Update `docs/PROGRESS.md` in place (concise; never delete history from Key Decisions):
   - **Last updated** date.
   - **Status table** if a module or version changed.
   - **Key Decisions**: any new choice (package, backend, schema, UX rule) with the reason.
   - **Completed**: features/files added, with verification results.
   - **Known Issues** and **Next Steps** (ordered, concrete, exact first action).
   - **Session Handoff** section (replace the previous one each time; it describes only the most recent chat):
     ```markdown
     ## Session Handoff (YYYY-MM-DD)
     - **Was working on:** <task, and how far it got>
     - **Uncommitted changes:** <files from git status, or "none">
     - **Waiting on the user:** <questions asked, files/decisions they must provide>
     - **User preferences from this chat:** <how they want things done>
     - **First action for the next chat:** <one concrete step>
     ```
3. Update `docs/SYSTEM_GUIDE.md` if a feature or code structure changed (relevant Part 2/3 entries + one line in Part 4 Feature Update Log).
4. Do not commit unless the user asks. If there are uncommitted changes, say so.
5. Finish by giving the user a ready-to-paste message for the new chat, for example:
   > Use the handoff skill and continue development. Last chat: <one-line summary>. Next: <first action>.

## Environment notes
- Flutter SDK: `C:\Users\User\Documents\Flutter\bin\flutter.bat` (not on PATH); Dart: `...\bin\dart.bat`.
  - PowerShell: `& "C:\Users\User\Documents\Flutter\bin\flutter.bat" analyze`. Windows PowerShell 5 lacks `&&`; PowerShell 7 has it.
- `flutter pub get` / `flutter build` may need to run outside the sandbox on this machine.
- Release APK: `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`; bump `version:` in `pubspec.yaml` first (current scheme `N.0.0+N`), then rename to `KJV-Bible-App-vN.apk`.
- Google Drive: earlier APKs went to the `KJV Bible App` Drive folder (ID in PROGRESS.md). Claude Code has no Drive access unless the user sets up Google Drive for Desktop or `rclone`. Never record an upload as done unless it really happened.
- UI imports use `package:material_ui/material_ui.dart` (Flutter 3.50 deprecates `package:flutter/material.dart`).
- Regenerate Drift code with `dart run build_runner build` after editing `app_database.dart`.
- Firestore rules/indexes deploy with `npx -y firebase-tools@latest deploy --only firestore` (project `kjv-bible-app-vitech`).
