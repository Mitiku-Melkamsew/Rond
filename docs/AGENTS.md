# Instructions for coding agents

Read `docs/SRS.md`, `docs/ARCHITECTURE.md` and `docs/THEMING.md` before changing anything. The SRS wins if they disagree.
Use the screen and route index in `docs/ARCHITECTURE.md` to find the owning page before tracing a UI change.

## Rules
- Clean Architecture per feature: `presentation -> domain <- data`. `domain` is pure Dart: no Flutter,
  Drift, Supabase or plugin imports.
- TDD: write the failing test first, then the simplest code, then refactor. Name tests with the
  requirement ID (for example `SHF-7 reports uncovered time`).
- Time only through the injected `Clock`. Times become text only through `TimeFormatter` / `CommunityTimeFormat`.
- Errors are values (`Result` and `Failure`), not exceptions across layers.
- State management is flutter_bloc (Cubit for simple screens, `DataScope`/`DataCubit` for streams,
  `SubmitCubit` for forms). get_it is the composition root (`lib/app/injection.dart`).
- Reads come from the local Drift snapshot; writes go online to Supabase (RPC or table) and are followed
  by a sync (`resyncAfter`). No offline write queue, no background sync, no push notifications.
- Colors, spacing, sizes and fonts come only from `lib/core/theme/` (see `docs/THEMING.md`). No hard-coded values in screens.
- Do not add features outside the SRS. Put ambiguity in SRS section 12 or ask the product owner.
- Never put a secret key (sb_secret_... or the legacy service_role key) in the app or in git.

## Implementation notes
`RotationGenerator`, `CoverageChecker`, `OverlapChecker`, `AffectedGuardsCalculator`, `NightViewBuilder`,
`AlarmPlanner`, and `RescheduleAlarms` are implemented and covered by unit tests. `NoopAlarmScheduler`
remains behind `AlarmScheduler` until the Android exact-alarm hardware spike chooses the notification/alarm plugin.
