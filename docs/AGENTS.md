# Instructions for coding agents

Read `docs/SRS.md` and `docs/ARCHITECTURE.md` before changing anything. The SRS wins if they disagree.

## Rules
- Clean Architecture per feature: `presentation -> domain <- data`. `domain` is pure Dart: no Flutter,
  Drift, Supabase or plugin imports.
- TDD: write the failing test first, then the simplest code, then refactor. Name tests with the
  requirement ID (for example `SHF-7 reports uncovered time`).
- Time only through the injected `Clock`. Times become text only through `TimeFormatter`.
- Errors are values (`Result` and `Failure`), not exceptions across layers.
- State management is flutter_bloc (Cubit for simple screens, Bloc where events matter). get_it is the
  composition root (`lib/app/injection.dart`).
- Reads come from the local Drift snapshot; writes go online to Supabase (RPC or table) and are followed
  by a sync. No offline write queue, no background sync, no push notifications.
- Do not add features outside the SRS. Put ambiguity in SRS section 12 or ask the product owner.
- Never put a secret key (sb_secret_... or the legacy service_role key) in the app or in git.

## Stubs waiting for tests (TDD)
`RotationGenerator`, `CoverageChecker`, `OverlapChecker`, `AffectedGuardsCalculator`, `AlarmPlanner`,
`RescheduleAlarms` all throw `UnimplementedError` or do nothing. Write their tests from the SRS, then implement.
