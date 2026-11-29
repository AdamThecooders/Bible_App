---
name: handoff
description: Session handoff for the KJV Bible App. Use at the START of a new conversation to load project progress and resume development at the correct step (read docs/PROGRESS.md), or at the END of a session / when the user says "handoff", "save progress", "update progress", or "continue development" to update docs/PROGRESS.md with what was done and what is next.
---

# KJV Bible App — Handoff Skill

Carries project state between conversations via `docs/PROGRESS.md`, so a fresh conversation never has to rely on chat memory.

## Mode A — Resume (new conversation)

1. Read, in order:
   - `AGENTS.md` (non-negotiable rules; already auto-loaded)
   - `docs/SYSTEM_SPECIFICATION.md` (master spec: 9 modules, 3 phases)
   - `docs/SYSTEM_GUIDE.md` (simple architecture & code structure guide)
   - `docs/PROGRESS.md` (current state, decisions, next steps)
2. Verify the recorded state against the repo (do not trust it blindly):
   - `git status` and `git log -n 10` (if git is available)
   - List `lib/core/` and `lib/features/` to confirm which modules exist
   - Run `C:\Users\User\Documents\Flutter\bin\flutter.bat analyze` and `flutter test` (PowerShell: use `;` and `if ($?) { ... }`, not `&&`)
3. Report to the user in a few lines: current phase, what is done, what is blocked/pending, and the proposed next step.
4. Per AGENTS.md rule 6: use `/plan`-style planning before coding the next phase, then implement one phase at a time, run `flutter analyze` + tests, and validate the emulator checklist before moving on.
5. Do not re-ask decisions already recorded under "Key Decisions" in PROGRESS.md.

## Mode B — Save (end of session / after finishing a milestone or feature)

Update `docs/PROGRESS.md` (keep it concise, edit in place, never delete history of decisions) AND update `docs/SYSTEM_GUIDE.md` whenever a new feature or code structure change was made:
1. **Status table**: mark each module Done / In progress / Not started.
2. **Completed this session**: files/features added, with verification results (analyze/test/build output).
3. **Key decisions**: any new choice (package, backend, schema) with the reason.
4. **Known issues / deviations** from the spec.
5. **Next steps**: ordered, concrete, with the exact first action.
6. Update the "Last updated" date.
Then tell the user the file is saved and that a new conversation can start by saying: *"Use the handoff skill and continue development."*

## Environment notes
- Flutter SDK: `C:\Users\User\Documents\Flutter\bin\flutter.bat` (not on PATH); Dart via `...\bin\dart.bat`.
- Package installs / `flutter pub get` / `flutter build` need to run outside the sandbox on this machine.
- UI imports use `package:material_ui/material_ui.dart` (Flutter 3.50 deprecates `package:flutter/material.dart`).
- Regenerate Drift code with `dart run build_runner build` after editing `app_database.dart`.
- PowerShell does not support `&&`.
