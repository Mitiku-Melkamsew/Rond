# Rond — Codebase Audit

| Field | Value |
| --- | --- |
| Document ID | ROND-AUD-2026-12-02 |
| Version | 1.0 |
| Date | 2026-12-02 |
| Status | Final |
| Commit reviewed | `c8f9b74` (`main`) |
| Application version | `1.0.0+1` |
| Toolchain | Flutter 3.38.7 stable · Dart 3.10.7 |
| Method | Static code review, analyzer, test suite, coverage, SQL/RLS review |
| Classification | Internal |

---

## 1. Executive summary

Rond is a Flutter/Android application backed by Supabase. The codebase demonstrates a mature, consistent implementation of feature-first Clean Architecture, with pure and well-tested domain logic, a deliberately offline-first data flow, and a strong database security layer built on row-level security (RLS), security-definer helpers, and validation triggers.

**Overall assessment: sound, with targeted remediation required.**

No critical or remotely exploitable vulnerabilities were identified. The highest-priority finding is a clearly inverted authorization expression on the schedule screen. Four medium-severity findings concern per-place route authorization, session-token storage, alarm lifecycle on logout, and the absence of CI/native-alarm tests. The remaining findings are low-severity hygiene, documentation, and consistency issues.

### Findings at a glance

| Severity | Count |
| --- | ---: |
| Critical | 0 |
| High | 1 |
| Medium | 4 |
| Low | 5 |
| Observations | 3 |

### Verification results

| Check | Command | Result |
| --- | --- | --- |
| Static analysis | `flutter analyze` | **No issues found** |
| Automated tests | `flutter test --coverage` | **139/139 passed** (57 test files) |
| Domain coverage | Derived from `coverage/lcov.info` | **99.5%** (1,328/1,335 lines) |
| Overall coverage, excluding generated `*.g.dart` | Derived from `coverage/lcov.info` | **95.3%** (6,636/6,960 lines) |
| Overall coverage, raw | Derived from `coverage/lcov.info` | **79.3%** (7,356/9,271 lines) |
| Formatting/debug residue | `dart format`, grep for `TODO/FIXME/print/debugPrint` | No debug prints or TODO markers in `lib/` |

The SRS target is ≥95% line coverage in `domain` and ≥80% overall, excluding generated files. Both targets are met when generated code is excluded. The raw figure is below 80% only because Drift’s generated `app_database.g.dart` is included; a CI gate that consumes raw `lcov.info` without exclusions would report a false failure.

---

## 2. Scope and methodology

### 2.1 In scope

- Flutter application under `lib/`, including all feature layers (`data`, `domain`, `presentation`).
- Android host code under `android/app/src/main/kotlin/`.
- Supabase migrations, RLS policies, RPCs, triggers, Edge Functions, and pgTAP security tests under `supabase/`.
- Repository configuration, documentation, and test suite.

### 2.2 Out of scope

- Dynamic penetration testing against a running Supabase project or device.
- Performance and battery profiling on physical hardware.
- Android Play Store policy review (e.g. exact-alarm entitlement).
- Dependency CVE scanning and `pub outdated` review.
- Accessibility and localization review beyond static inspection.

### 2.3 Approach

1. Read `docs/SRS.md`, `docs/ARCHITECTURE.md`, `docs/AGENTS.md`, and `README.md` to establish intended behavior and constraints.
2. Reviewed every feature vertically (data source → repository → use case → bloc → page/widget).
3. Reviewed all SQL migrations and Edge Functions for authorization, integrity, and privilege boundaries.
4. Cross-checked SRS requirements against implementation, especially permissions, offline behavior, time zones, and alarms.
5. Ran `flutter analyze` and `flutter test --coverage`; calculated coverage from `coverage/lcov.info`.
6. Verified high-risk findings directly against the pinned dependency source where relevant.

---

## 3. Detailed findings

### AUD-01 — Inverted manager check on the schedule screen

| Field | Value |
| --- | --- |
| Severity | **High** |
| Area | Authorization / presentation logic |
| Location | `lib/features/schedule/presentation/pages/schedule_page.dart:134-136` |
| Status | Open |

**Evidence**

```dart
final canManage =
    auth is! Authenticated ||
    sl<Permissions>().canEditShift(auth.user, placeId);
```

The condition is inverted. It is `true` when the user is **not** authenticated. The intended expression is almost certainly:

```dart
final canManage =
    auth is Authenticated &&
    sl<Permissions>().canEditShift(auth.user, placeId);
```

**Impact**

While the route is normally protected by the router and writes are ultimately rejected by RLS, the screen enables all management affordances (quick replace, add guard, gap actions) whenever the session is absent or expires while the page is mounted. It also grants manager UI in isolated widget tests or previews where `AuthBloc` is unavailable. This is a defense-in-depth and correctness failure in a core editing screen.

**Recommendation**

- Correct the operator to `&&`.
- Extract the check into a single helper (or `RoleGate`) to avoid divergent permission logic across pages.
- Add a widget test asserting that an unauthenticated or non-manager user does not see edit controls.

**Effort:** Small (under one hour plus test).

---

### AUD-02 — Per-place authorization is not enforced by the router

| Field | Value |
| --- | --- |
| Severity | **Medium** |
| Area | Authorization / navigation |
| Location | `lib/app/router.dart:56-65`; place routes at `:136-179`; `lib/features/places/presentation/pages/manage_place_page.dart:46-47,180-226` |
| Status | Open |

**Evidence**

The redirect only checks that the user manages *something*:

```dart
if (!permissions.canAccessManageRoute(user) && loc.startsWith('/manage')) {
  return '/places';
}
```

It separately checks the general-admin routes (`/manage/users`, `/manage/places`, `/manage/time-zone`), but never validates a `placeId` against `user.coordinatorPlaceIds`. `ManagePlacePage` gates only the rename/delete menu by `canManagePlaces` (general admin), while the schedule, members, rotation, and announcement tiles are rendered without a per-place check.

**Impact**

A coordinator of place A who follows a deep link to `/manage/place/B` sees place B’s management hub with enabled actions. Attempting a write fails at the server, so data integrity is preserved, but the experience is confusing and the UI contradicts the permission model. This is a defense-in-depth gap rather than a data breach.

**Recommendation**

- Add `Permissions.canManagePlace(CurrentUser user, String placeId)` (the predicate already exists on `CurrentUser`).
- In the router redirect, resolve the `placeId` path parameter for `/manage/place/:placeId/...` and redirect unauthorized users to their landing route.
- Apply the same predicate to the management hub’s action tiles and generation button.

**Effort:** Small to medium (one to two hours including tests).

---

### AUD-03 — Session tokens are stored in unencrypted SharedPreferences

| Field | Value |
| --- | --- |
| Severity | **Medium** |
| Area | Security / session persistence |
| Location | `lib/main.dart:15-18`; `pubspec.yaml` |
| Status | Open |

**Evidence**

```dart
await Supabase.initialize(
  url: Env.supabaseUrl,
  anonKey: Env.supabasePublishableKey,
);
```

No `authOptions` or `localStorage` is supplied. In the pinned `supabase_flutter 2.12.0`, the default is `SharedPreferencesLocalStorage`, which persists the session JSON in plain SharedPreferences. There is no `flutter_secure_storage` dependency. `AndroidManifest.xml` also does not set `android:allowBackup="false"` or backup rules, so app data can be included in Android cloud backups by default.

This conflicts with **NFR-SEC-2** (“Session tokens are stored in secure storage”).

**Impact**

An attacker with physical access to an unlocked/rooted device, or with access to a device backup, may recover session tokens and impersonate the user until token expiry/revocation.

**Recommendation**

- Implement a `LocalStorage` backed by `flutter_secure_storage` (Android Keystore) and pass it through `FlutterAuthClientOptions`.
- Disable Android Auto Backup or exclude the auth preferences in `data_extraction_rules.xml` / `full_backup_content.xml`.
- Document the storage decision in the architecture/security documentation.

**Effort:** Small to medium (dependency, adapter, manifest rules, tests).

---

### AUD-04 — Signing out does not cancel scheduled alarms

| Field | Value |
| --- | --- |
| Severity | **Medium** |
| Area | Alarm lifecycle / privacy |
| Location | `lib/features/auth/data/repositories/auth_repository_impl.dart:39-44`; `lib/features/auth/presentation/blocs/auth_bloc.dart:28-31` |
| Status | Open |

**Evidence**

```dart
Future<void> signOut() async {
  try {
    await _remote.signOutLocal();
  } catch (_) {}
  await _local.clearSnapshot(); // AUTH-6
}
```

The Drift snapshot is cleared, but native alarms are stored separately in `AlarmStore` and registered with `AlarmManager`. They are cleared only by `RescheduleAlarms.cancelAll()`, which runs on startup, after sync, and after alarm-setting changes — not on logout.

**Impact**

After logout, the previous user’s shift alarms can still ring until the app restarts or another sync occurs. On a shared or handed-over device this is a privacy and correctness issue.

**Recommendation**

- Inject the alarm scheduler (or `RescheduleAlarms`) into the sign-out flow and call `cancelAll()` before/after clearing the snapshot.
- Consider the same treatment for account switching and session invalidation.
- Add a test that logout clears native alarms.

**Effort:** Small.

---

### AUD-05 — No CI pipeline and no native alarm tests

| Field | Value |
| --- | --- |
| Severity | **Medium** |
| Area | Quality assurance / critical path |
| Location | Repository root; `android/app/src/main/kotlin/com/rond/rond/alarms/` |
| Status | Open |

**Evidence**

There is no `.github/workflows`, `.gitlab-ci.yml`, or equivalent CI configuration. There are no Kotlin/JVM tests for the native alarm engine (`AlarmBootReceiver`, `AlarmTriggerReceiver`, `RondAlarmManager`, `AlarmRingService`). The SRS states that targets are enforced in CI.

**Impact**

The most failure-prone area — exact alarms, boot rescheduling, time-zone changes, foreground-service ringing, and permission fallback — is verified only indirectly through Dart abstractions. Regressions in Kotlin or manifest wiring will not be detected by `flutter test`.

**Recommendation**

- Add CI running `dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test`, and `supabase test db`.
- Configure coverage exclusions for generated files in the CI gate.
- Add instrumentation/unit tests for boot rescheduling and exact-alarm permission fallback.
- Treat the native alarm path as a release checklist item on a physical device.

**Effort:** Medium.

---

### AUD-06 — Wall-clock time bypasses the injected Clock

| Field | Value |
| --- | --- |
| Severity | **Low** |
| Area | Testability / time handling |
| Location | `lib/features/schedule/presentation/pages/schedule_page.dart:60` |
| Status | Open |

**Evidence**

```dart
final ended = !s.end.isAfter(DateTime.now().toUtc());
```

The other two direct uses (`shift_detail_page.dart:96`, `guard_home_section.dart:46`) are guarded by `sl.isRegistered<Clock>()` and therefore act as test fallbacks. The schedule quick-sheet use has no such fallback and bypasses the project’s `Clock` abstraction.

**Impact**

Behavior cannot be tested deterministically around shift boundaries, and the page can disagree with domain logic that uses the injected clock.

**Recommendation**

Resolve `Clock` from DI in the page/bloc and use `clock.now()`.

**Effort:** Small.

---

### AUD-07 — “Active guard” is not enforced server-side on shift assignment

| Field | Value |
| --- | --- |
| Severity | **Low** |
| Area | Data integrity / authorization |
| Location | `supabase/migrations/20261123000002_security.sql:175-178` |
| Status | Open |

**Evidence**

`shift_guards_insert` verifies that the caller manages the shift’s place and that the shift has not ended, but it does not verify that the assigned user is an active guard. SRS **SHF-8** permits assigning “any active guard in the system”, including guards from another place; cross-place assignment is therefore intentional, but inactive/non-guard users are not excluded server-side.

**Impact**

A direct API call could assign an inactive user or a coordinator-only member to a shift. The client filters for active guards, so this requires bypassing the UI.

**Recommendation**

Add a trigger or RPC-side check that the referenced user is `is_active = true` and `is_guard = true` at assignment time. Do not block existing assignments when a guard later becomes inactive (SHF-10 requires those to remain visible).

**Effort:** Small.

---

### AUD-08 — `AddMembers` can partially succeed without refreshing local state

| Field | Value |
| --- | --- |
| Severity | **Low** |
| Area | Consistency / offline sync |
| Location | `lib/features/members/domain/usecases/add_members.dart:28-38` |
| Status | Open |

**Evidence**

The use case inserts members sequentially and returns immediately on the first error:

```dart
for (final id in userIds) {
  final r = await _repo.addMember(...);
  if (r is Err<void>) return r;
}
return resyncAfter(_sync, const Ok<void>(null));
```

Members added before the failure are committed, but the local snapshot is not refreshed until the next sync.

**Impact**

The UI may show a stale member list after a partial failure, and the user may retry, producing duplicate-attempt errors.

**Recommendation**

Resync even when a later add fails, or move the operation into a single transactional RPC. Consider surfacing which members were added.

**Effort:** Small.

---

### AUD-09 — Personal data committed in a tracked SQL snippet

| Field | Value |
| --- | --- |
| Severity | **Low** |
| Area | Privacy / repository hygiene |
| Location | `supabase/snippets/Untitled query 430.sql:1-4` |
| Status | Open |

**Evidence**

The tracked snippet contains a real-looking name and phone number. The file is committed to git.

**Impact**

Unnecessary personal data exposure in repository history and clones.

**Recommendation**

Remove the snippet, replace it with placeholders, and purge it from history if the repository is shared. Prefer `first_admin.sql.example` for onboarding.

**Effort:** Small (history rewrite requires coordination).

---

### AUD-10 — Documentation, theming, and role-gating drift

| Field | Value |
| --- | --- |
| Severity | **Low** |
| Area | Maintainability |
| Location | `docs/AGENTS.md:22-23`; `lib/features/schedule/presentation/widgets/quick_replace_sheet.dart:227`; `lib/features/auth/presentation/widgets/role_gate.dart` |
| Status | Open |

**Evidence**

- `docs/AGENTS.md` still says `NoopAlarmScheduler` remains and that the Android alarm spike is pending, while the native implementation is complete.
- A hard-coded `fontSize: 22` remains in the quick-replace sheet despite the project’s design-token rules.
- `RoleGate` exists but is used only once; most pages repeat inline permission checks.

**Impact**

Documentation misleads contributors; hard-coded values undermine the design system; duplicated permission checks increase the chance of drift (as in AUD-01/AUD-02).

**Recommendation**

Update `AGENTS.md`, replace the hard-coded size with a theme token, and adopt `RoleGate` (or a small permission helper) consistently.

**Effort:** Small.

---

## 4. Observations

### OBS-01 — Time-zone callback runs inside the snapshot transaction

`lib/features/sync/data/datasources/snapshot_local_datasource.dart:51` invokes `_onTimeZone` before the transaction commits. The `watchTimeZone()` subscription in `lib/app/injection.dart:59` normally corrects the in-memory value after commit, but a rollback after the callback could briefly leave `CommunityTime` ahead of persisted state. Calling the callback after a successful commit would make the invariant explicit.

### OBS-02 — Raw coverage will fail an unconfigured 80% gate

Raw `lcov.info` reports 79.3% because generated Drift code is included. The SRS excludes generated files; excluding `*.g.dart` yields 95.3%. CI must apply the same exclusion (or use coverage tooling that ignores generated files), otherwise the gate reports a false failure.

### OBS-03 — One widget test logs a missed tap

`test/features/members/presentation/pages/members_and_admin_pages_test.dart:396` logs a warning that the “Use custom password instead” target was off-screen or obscured. The test still passes, but the interaction should use `ensureVisible`/scrolling to avoid future flakiness.

---

## 5. What is working well

- **Architecture:** Feature-first Clean Architecture is consistently applied. Domain layers have no Flutter or Supabase dependencies; data sources and repositories are separated; blocs are resolved at route/screen boundaries.
- **Domain logic:** Rotation generation, lineup planning, coverage-gap detection, overlap detection, duty resolution, affected-guard calculation, and alarm planning are pure, injectable, and effectively fully covered by tests.
- **Backend security:** RLS is enabled on every table; helper functions are `security definer` with `search_path = ''`; grants are column-scoped; triggers prevent unauthorized coordinator changes and last-admin removal; slot/fixed-slot integrity and slot overlap are validated; shift mutations are atomic RPCs.
- **Offline-first behavior:** Snapshot replacement is atomic, the current user is derived from the local snapshot, writes require connectivity, and successful writes trigger a resync.
- **Time handling:** `CommunityTime` centralizes UTC/community conversions; `TimeFormatter` is the single formatting boundary; the persisted time zone is loaded at startup via a Drift stream.
- **Native alarms:** Boot/time-zone rescheduling, exact-alarm permission detection with an inexact fallback, stable 31-bit alarm IDs, full-screen intent, wake locks, and auto-stop are all implemented thoughtfully.
- **Hygiene:** `flutter analyze` is clean; there are no debug prints or unresolved TODO/FIXME markers in `lib/`; the UI uses shared widgets and design tokens in most places.

---

## 6. Remediation roadmap

### Immediate (before next release)

1. **AUD-01** — fix the inverted `canManage` condition and add a regression test.
2. **AUD-02** — enforce per-place authorization in the router and management hub.
3. **AUD-03** — move session storage to encrypted storage and harden Android backup.
4. **AUD-04** — cancel alarms on logout and account switch.

### Short term (next iteration)

5. **AUD-05** — add CI (format, analyze, test, pgTAP) with coverage exclusions; add native alarm tests.
6. **AUD-06** — replace the remaining wall-clock call with `Clock`.
7. **AUD-07** — add the active-guard check for new shift assignments.
8. **AUD-08** — make member addition atomic or resync on partial failure.

### Housekeeping

9. **AUD-09** — remove the personal-data snippet.
10. **AUD-10** — update `AGENTS.md`, replace hard-coded styling, consolidate role checks.
11. **OBS-01/02/03** — move the time-zone callback after commit, configure coverage exclusions, stabilize the widget test.

### Suggested acceptance checks after remediation

- `flutter analyze` remains clean.
- `flutter test` passes, including new tests for unauthenticated schedule access, per-place routing, logout alarm cancellation, and partial member-add failure.
- A coordinator cannot render another place’s management actions.
- Session storage contains no readable Supabase token in SharedPreferences.
- No alarms remain scheduled after logout.
- CI fails on formatting, analyzer, test, or RLS-test regressions.

---

## 7. Appendix

### A. Commands used

```powershell
flutter analyze
flutter test --coverage
flutter --version
git rev-parse --short HEAD
git status --short
```

Coverage was computed from `coverage/lcov.info`, including separate aggregates for `lib/features/*/domain/**` and for all files excluding `*.g.dart`.

### B. Severity definitions

| Severity | Definition |
| --- | --- |
| Critical | Directly exploitable data breach, privilege escalation, or data loss with no mitigating control. |
| High | Security-relevant logic defect or high-impact functional bug; mitigating controls may exist but should not be relied upon. |
| Medium | Requirement violation or meaningful risk to privacy, integrity, or operability; exploitation requires specific conditions. |
| Low | Hygiene, consistency, maintainability, or defense-in-depth issue with limited direct impact. |
| Observation | Not a defect, but a risk or improvement worth recording. |

### C. Review constraints

This audit is based on static review and automated tests at commit `c8f9b74`. No running device, production database, or live Supabase project was exercised. Findings should be validated in a staging environment before closing the associated remediation items.
