# Rond: Flutter Architecture

**Version:** 1.1 | **Companion to:** Rond SRS | **Audience:** developers and AI coding agents

This document says HOW the Flutter app is built. The SRS says WHAT it must do; if they disagree, the SRS wins and this document is fixed. Backend details (tables, security rules, functions) are in the `rond-backend` package.

## 1. Principles

1. **Offline-first reads.** Every screen reads only from the local SQLite snapshot. No screen waits for the network.
2. **Online-only writes.** Edits go straight to Supabase. Offline, edit controls are disabled. There is no write queue and no conflict handling.
3. **Clean Architecture.** Presentation depends on domain; data depends on domain; domain depends on nothing.
4. **TDD.** Failing test first, then code. Domain logic is pure Dart and fully unit-tested.
5. **Server is authoritative.** The app hides controls by role, but row-level security decides what is allowed.

## 2. Technology choices

| Concern | Choice | Notes |
| --- | --- | --- |
| Language, UI | Flutter (stable), Dart | Android only, minimum Android 8.0 (API 26) |
| State and DI | flutter\_bloc + get\_it | Blocs/Cubits are registered in the composition root or created by a page |
| Navigation | go\_router | Role checks only hide routes; the server enforces |
| Local database | drift on SQLite | Read-only mirror of the snapshot, plus local settings |
| Backend client | supabase\_flutter | Anon key only; session stored by the SDK |
| Connectivity | connectivity\_plus | Drives the offline indicator and sync triggers |
| Calling | url\_launcher | Opens the dialer with a `tel:` link |
| Time zones | timezone | Converts slot times using the community time zone |
| Testing | flutter\_test, bloc\_test, mocktail, drift in-memory, pgTAP | See section 9 |
| Lints | flutter\_lints (or stricter) | `flutter analyze` must be clean |

Pin exact package versions when the project is created, and prefer versions at least two weeks old.

**HTTP:** all backend calls go through `supabase_flutter`, which handles tokens and refresh. Dio is not needed. If it is added later, keep it behind the remote data-source interfaces in `data`.

**Spike required (alarms):** alarm scheduling sits behind an interface (section 7). Before choosing the implementation, build a small spike with `flutter_local_notifications` exact scheduling and compare it with a dedicated alarm package on a low-end Android phone with battery saver on. Pick whichever rings reliably with the screen off.

## 3. Folder structure

```
lib/
  main.dart                  # starts the app
  app/
    app.dart                 # MaterialApp.router and app-level providers
    router.dart              # central route table and route guards
    injection.dart           # get_it composition root
    di/                      # feature dependency registration
  core/
    clock/                   # injected Clock
    config/ connectivity/ data/
    l10n/ result/ text/ theme/ time/ util/ widgets/
  features/
    auth/ alarms/ announcements/ members/
    places/ schedule/ settings/ sync/
      domain/                 # entities, repository interfaces, use cases
      data/                   # data sources, models, repository implementations
      presentation/           # blocs, pages, feature-specific widgets
test/                         # unit, widget, and application tests
supabase/
  migrations/                 # database changes
  tests/                      # pgTAP security and integrity tests
```

Dependencies point inward: presentation uses domain, data implements domain interfaces, and domain remains independent of Flutter, Drift, Supabase, and plugins. A feature must not import another feature's `data` or `presentation`; use that feature's domain API or a shared core abstraction instead. The `sync/presentation/widgets` directory is an intentional cross-feature UI exception for shared sync and change-summary components. The current app also has cross-feature domain contracts (for example alarms consumes places `WatchGuardHome`, and members exposes schedule `AffectedRow` in state); keep these dependencies explicit rather than copying models or reaching across layers.

## 4. Features and responsibilities

| Feature | Responsibility | SRS |
| --- | --- | --- |
| auth | Login with phone and password, session, logout, current user and roles | AUTH |
| places | Places list, place management, duty lookup, place updates | DUT, CAL, PLC, UPD |
| schedule | Rotation generation, night editing, coverage, affected guards | ROT, SHF, AFF |
| members | Users and memberships, guard order, fixed slots | USR, MEM |
| announcements | Read, post, edit, delete | ANN |
| alarms | Alarm planning/settings and My Shifts | ALM, MYS |
| sync | Snapshot download and atomic local replace, last-synced state, triggers | SYN |
| settings | Manage dashboard and community time zone | PLC, USR |

General-admin workflows are composed from `settings`, `places`, and `members`; there is no separate `admin` feature.

## 5. Domain core (pure Dart, no Flutter, no Drift, no Supabase)

Every rule that matters lives here and is unit-tested first.

```dart
abstract interface class Clock { DateTime now(); }          // injected, never DateTime.now()

class DutyResolver {                                        // BR-4, DUT-1..3
  List<Shift> onDuty(List<Shift> shifts, DateTime now);     // start <= now < end
  Shift? nextShift(List<Shift> shifts, DateTime now);       // earliest start > now
}

class RotationGenerator {                                   // BR-1..3, ROT-1..3
  // Continues the rotation (BR-1b): each rotating guard moves one slot later than on the latest night with shifts; the formula is for the first run only. One shift per slot per night, even when no guard is assigned.
  // Skips any (slot, night) that already has a shift.
  List<GeneratedShift> generate({
    required Place place, required List<Slot> slots,
    required List<Member> guards,            // rotating guards ordered by rotation_order, plus fixed guards
    required DateTime fromNight, required int nights,
    required Set<SlotNight> existing,        // slot/night pairs that already have a shift
    required CommunityTime time,
  });
}

class CoverageChecker {                                     // SHF-7
  // Uncovered ranges inside each night window (first slot start to last slot end).
  List<TimeRange> uncovered(List<Shift> shifts, List<TimeRange> nightWindows);
}

class OverlapChecker {                                      // SHF-9
  List<Overlap> doubleBookings(List<Shift> allShifts, String guardId);   // across places
}

class AffectedGuardsCalculator {                            // AFF-1..3
  List<AffectedGuard> compute(List<Shift> before, List<Shift> after, DateTime now);
}

class AlarmPlanner {                                        // ALM-1, ALM-4, ALM-6
  List<PlannedAlarm> plan({
    required String userId, required List<Shift> shifts, required DateTime now,
    required Duration lead, required Duration horizon, required Set<String> disabledShiftIds,
  });
}

class Permissions {                                         // hides controls; RLS is the real rule
  bool canEditShift(CurrentUser u, String placeId);
  bool canPostAnnouncement(CurrentUser u, String? placeId);   // null = all places (GA only)
  // ...mirrors the SRS section 6 matrix
}
```

`CommunityTime` converts between community wall-clock time and UTC. It lives in `core/time` and uses the `timezone` package; time reads should use the injected `Clock`.

## 6. Data flow

```
READ   Drift DAO stream -> repository (maps rows to entities) -> use case
       -> Bloc/Cubit state -> widget

WRITE  widget -> use case -> repository -> Supabase (RPC or table write)
       -> on success: SyncSnapshot -> local replace -> streams update the UI
       -> offline: use case returns Failure.offline, the UI shows 'Connect to edit'
```

**Backend calls the app makes**

| Purpose | Call |
| --- | --- |
| Login | `auth.signInWithPassword(email: '<digits>@rond.local', password)` |
| Sync | RPC `get_snapshot()` returns one JSON document |
| Save a shift | RPC `save_shift(shift_id, start_at, end_at, guard_ids)` |
| Generate | RPC `replace_generated_shifts(place, from, to, shifts)` |
| Members, slots, place settings, announcements | normal table inserts, updates, deletes |
| Create user, edit user (profile and sign-in phone), reset password | Edge Functions `create-user`, `update-user`, `reset-password` |

## 7. Sync and alarms

**SyncSnapshot** (use case):

1. Call `get_snapshot()`.
2. Parse the DTO (a JSON fixture of a real snapshot is the contract test).
3. Replace all local tables in ONE Drift transaction.
4. Store the last-synced timestamp.
5. Run `RescheduleAlarms`.

If any step fails, the old snapshot stays. Triggers: app start, connectivity regained while open, pull-to-refresh, and right after a successful write. No background sync.

**Alarms:** `AlarmPlanner` (pure) decides WHAT; an `AlarmScheduler` interface (`scheduleAll(List<PlannedAlarm>)`, `cancelAll()`) does it, implemented in `data`. `RescheduleAlarms` cancels everything and schedules again from the local snapshot. It runs after every sync and after device reboot (boot receiver). The app must request the exact-alarm and notification permissions the Android version requires, and show a short guide for battery-optimization settings. Alarm settings (global on or off, lead time, disabled shift ids) are local Drift tables, never synced.

**App start offline:** show cached data immediately from Drift; start sync in the background; never block the first screen on the network.

## 8. Presentation rules

- Widgets contain layout only. Logic lives in use cases and domain services.
- Blocs and Cubits expose immutable state; widgets do not access Drift or Supabase directly. Repositories are injected through use cases or, for simple stream-driven views, through the presentation composition root.
- The 'on duty now' view recomputes at shift boundaries with a timer driven by the injected Clock.
- Use Material 3, large tap targets, and the shared theme. Pages should compose core widgets and feature widgets rather than recreate shared patterns.
- Most copy is currently inline English; `core/l10n/app_strings.dart` contains only commonly reused strings and is not a complete localization system. Keep strings consistent and do not claim new text is localized.

### Screen and route index

Routes are declared in [lib/app/router.dart](../lib/app/router.dart). For a route-level behavior, start at the page below, then follow its Bloc/use case into the same feature's `domain` and `data` folders.

| Screen / workflow | Route | Main page or widget |
| --- | --- | --- |
| Splash | `/splash` | `lib/features/auth/presentation/pages/splash_page.dart` |
| Login | `/login` | `lib/features/auth/presentation/pages/login_page.dart` |
| Session ended | `/session-ended` | `lib/features/auth/presentation/pages/session_ended_page.dart` |
| Places (home) | `/places` | `lib/features/places/presentation/pages/places_page.dart` |
| My Shifts | `/my-shifts` | `lib/features/alarms/presentation/pages/my_shifts_page.dart` |
| News | `/news` | `lib/features/announcements/presentation/pages/news_page.dart` |
| Manage dashboard | `/manage` | `lib/features/settings/presentation/pages/manage_page.dart` |
| Place overview | `/manage/place/:placeId` | `lib/features/places/presentation/pages/manage_place_page.dart` |
| Place schedule | `/manage/place/:placeId/schedule` | `lib/features/schedule/presentation/pages/schedule_page.dart` |
| Edit a night | `/manage/place/:placeId/night` | `lib/features/schedule/presentation/pages/night_editor_page.dart` |
| Default rotation setup | `/manage/place/:placeId/rotation` | `lib/features/schedule/presentation/pages/rotation_setup_page.dart` |
| Rotation preview | `/manage/place/:placeId/rotation/preview` | `lib/features/schedule/presentation/pages/rotation_preview_page.dart` |
| Place members | `/manage/place/:placeId/members` | `lib/features/members/presentation/pages/members_page.dart` |
| Member details | Pushed from Members | `lib/features/members/presentation/pages/member_detail_page.dart` |
| Add a place member | `/manage/place/:placeId/members/add` | `lib/features/members/presentation/pages/add_member_page.dart` |
| Place updates | `/manage/place/:placeId/updates` | `lib/features/places/presentation/pages/place_updates_page.dart` |
| Post/edit announcement | `/announcement/new`, `/announcement/edit`, `/manage/place/:placeId/announcement` | `lib/features/announcements/presentation/pages/new_announcement_page.dart` |
| Manage users | `/manage/users` | `lib/features/members/presentation/pages/admin_users_page.dart` |
| Add a user | `/manage/users/add` | `lib/features/members/presentation/pages/add_user_page.dart` |
| Add place | `/manage/places/add` | `lib/features/places/presentation/pages/add_place_page.dart` |
| Community time zone | `/manage/time-zone` | `lib/features/settings/presentation/pages/time_zone_page.dart` |
| Tonight across places | `/manage/tonight` | `lib/features/schedule/presentation/pages/tonight_timeline_page.dart` |
| Availability | `/availability` | `lib/features/auth/presentation/pages/availability_page.dart` |
| Availability date picker / saved result | `/availability/pick-date`, `/availability/saved` | `lib/features/auth/presentation/pages/return_date_picker_page.dart`, `availability_saved_page.dart` |
| Account and profile | `/account`, `/account/profile`, `/account/display`, `/account/password` | `lib/features/auth/presentation/pages/account_page.dart`, `profile_page.dart`, `display_page.dart`, `change_password_page.dart` |
| Alarm guide and ringtone | `/alarm-guide`, `/account/alarm`, `/account/alarm/ringtone` | `lib/features/alarms/presentation/pages/alarm_guide_page.dart`, `ringtone_page.dart` |
| Affected guards | `/affected` | `lib/features/schedule/presentation/pages/affected_guards_page.dart` |

## 9. Testing strategy (TDD)

| Layer | What is tested | How |
| --- | --- | --- |
| Domain services | Every rule in section 5, including the SRS 3.6 rotation table | Plain unit tests, injected fake Clock |
| Use cases | Orchestration, offline failure, error mapping | mocktail fakes for repositories |
| Data | Drift schema, atomic snapshot replace, DTO parsing, mappers | drift in-memory database, JSON fixtures |
| Presentation | Key screens and states (loading, offline, empty, error) | bloc\_test for Blocs and Cubits; widget tests with mock Blocs |
| Backend security | Roles, past-shift read-only, integrity constraints | pgTAP tests in `supabase/tests/` |
| Critical flows | Login, duty lookup offline, schedule edits | Widget/application tests in `test/`; no `integration_test/` suite is currently present |

Rules:

- Red, green, refactor. Commit the failing test first when practical.
- Test names carry the requirement ID, for example `SHF-7 warns about uncovered time`.
- Before sharing changes, run `dart format`, `flutter analyze`, and the focused tests; run the full `flutter test` suite for broad refactors.
- Add or update pgTAP tests for database RPC and policy changes.

## 10. Build order for agents

Follow the SRS release plan. Within R1, each task is test-first:

1. `core`: Clock, Result and Failure, CommunityTime.
2. `places/domain`: entities, DutyResolver (all DUT cases).
3. `sync/data`: Drift tables, snapshot DTO, atomic replace, last-synced state.
4. `auth`: login use case, session, offline start with cached data.
5. `places/presentation`: Places list and Place detail with Call buttons, offline indicator.
6. `sync/presentation`: triggers (start, connectivity, pull-to-refresh).
7. Then R2 onward: members, RotationGenerator, shift editing, CoverageChecker, AffectedGuardsCalculator; then alarms; announcements; admin.

## 11. Conventions

- No `DateTime.now()` outside `SystemClock`. All stored times are UTC; convert for display only.
- Entities are immutable; data models (DTOs, Drift rows) never leave `data`.
- Errors are values: repositories return `Result`, use cases map to typed `Failure`s (offline, unauthorized, validation, unknown).
- Never put the service-role key in the app or in git. Secrets come from build-time configuration, not source files.
- One responsibility per file; small files; names match requirement language (shift, slot, night, on duty).
- Do not add features outside the SRS. Ambiguity goes into SRS section 12 or to the product owner.
