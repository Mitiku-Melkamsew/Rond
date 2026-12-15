# Software Requirements Specification: Rond, Community Night Watch App

**Version:** 1.3 | **Date:** 2026-12-15 | **Audience:** developers and AI coding agents

## 1. Introduction

### 1.1 Purpose

This document specifies the requirements for Rond, a mobile application that helps a community coordinate its rotating night watch (the rond). It is the single source of truth for WHAT the system must do. Developers and coding agents MUST read it fully, including Section 9 (development constraints), before implementing or changing anything.

### 1.2 Scope

The community has several watch places. Each place has a coordinator and guards who watch in rotating shifts. Today, schedule changes and cross-place enquiries are done by phone calls from memory. Rond provides:

- a per-place rotating schedule with permanent slots and manual overrides,
- an instant 'who is on duty now, and what is their number' lookup for any place, with one-tap calling,
- local alarms for guards who have smartphones,
- a list of guards affected by a schedule change, so the coordinator can call them,
- announcements to all places or to one place,
- offline viewing of all data.

Rond does NOT make calls itself, send SMS, or send push notifications.

### 1.3 Conventions

- MUST / SHALL = mandatory; SHOULD = recommended; MAY = optional.
- Requirement IDs look like `SHF-3`. Tests SHOULD reference the ID they verify.
- Priority: **P1** = first release (MVP), **P2** = later release.

### 1.4 Definitions

| Term | Meaning |
| --- | --- |
| Rond | The community night watch |
| Place | A watch location with its own schedule, coordinator and guards |
| Slot | A repeating time window within a night at a place (e.g. 05:00 to 07:00) |
| Shift | A concrete instance of a slot on a specific night, with assigned guards |
| Rotating guard | A guard whose slot moves one position later each night |
| Fixed guard | A guard with a permanent slot at a place |
| Coordinator | Manages one place (the former 'admin' and 'coordinator' are one role) |
| General admin (GA) | Has all capabilities across all places |
| Smartphone guard | A guard who uses the app |
| Basic-phone guard | A guard with a basic phone; listed in the system, never logs in |
| Snapshot | The local read-only copy of all synced data |

## 2. Overall Description

### 2.1 Product perspective

A new Android mobile application (Flutter) with a hosted Supabase backend (PostgreSQL, Auth, row-level security, Edge Functions). Each phone keeps a local SQLite snapshot so the app is usable without network.

### 2.2 Users and roles

Roles are not mutually exclusive. A person may be a guard, a coordinator, or both. The general admin may also be a guard.

| Role | Description |
| --- | --- |
| General admin | Full control over all places, users, schedules and announcements |
| Coordinator | Full control over their own place(s): members, rotation, shifts, announcements |
| Guard | Reads schedules, numbers and announcements; manages own alarm settings |

Coordinator is a per-place flag (a user can coordinate several places). General admin is a flag on the user.

### 2.3 Operating environment

- Android only (no iOS users). Distribution is by direct APK now, with a Play Store release possible later, so alarm and permission handling SHOULD sit behind an interface that can be adapted to store policies. Minimum supported version is Android 8.0 (API 26).
- Many phones have poor or no connectivity during shifts.

### 2.4 Assumptions and dependencies

- A-1: All users share one time zone, stored as a single community-wide server setting (confirmed by the product owner). The community is in East Africa Time (UTC+3, no daylight saving); the default IANA name is Africa/Nairobi.
- A-2: Scale: up to 50 places, 1,000 users, about 5,000 shifts in the sync window.
- A-3: Everyone with an account is a trusted community member; all authenticated users may see all names and phone numbers.
- A-4: Supabase free tier is used. It has storage, bandwidth and inactivity-pause limits that are handled in NFR-REL.

### 2.5 Out of scope

Push notifications, SMS, in-app calling or chat, iOS, background sync, offline editing, conflict resolution, guard attendance confirmation ('I am awake'), and any 'mark as informed' tracking.

## 3. Domain Rules

### 3.1 Slots and nights

- A place has an ordered list of slots. Each slot defines a watch window via start and end times (`start_time`, `start_day_offset` where 0 = same calendar date as the night begins and 1 = after midnight, and `duration_minutes`). Slots do not carry a user-facing guards-per-slot limit; each shift holds the guards assigned to it. Slot durations are independent: any slot may have a different duration from the others, within the same place or across places (e.g. a 1-hour slot at 03:00 and a 3-hour slot at 05:00). Slots of one place MUST NOT overlap on the same night, and need not be contiguous.
- A 'night' is identified by the calendar date on which it begins. A shift's `start_at` and `end_at` are absolute instants (UTC) so shifts crossing midnight work.

### 3.2 Rotation rule (BR-1)

Let `k` = number of slots at the place. Active rotating guards are active members (`is_active = true`, `is_guard = true`) with no fixed slot. On any given starting night (today's active or upcoming night `fromNight`), rotating guards assigned to the same slot form a co-assigned shift group and move forward together one slot later each subsequent night, wrapping back to the first slot after the last (`slot_index(night + d) = (slot_index(night) + d) mod k`).

For example, if Abebe and Kebede are both assigned to Slot 1 today, both move together to Slot 2 tomorrow, Slot 3 the next night, and so on.

CONTINUITY (BR-1b): Generation resolves each active rotating guard's starting position in priority order:
1. **Today's lineup / explicit setup:** Slot assignments supplied in rotation setup or already present on today's (`fromNight`) shifts keep paired guards together and advance by one slot per night.
2. **Prior continuity:** If no lineup is supplied on `fromNight`, each rotating guard advances from their slot on the most recent earlier night (`+1` per elapsed day, `mod k`).
3. **Fallback anchor formula:** Only when neither today's shifts nor prior nights exist, `slot_index(i, d) = (floor(i / g) + d) mod k`, where `i` is `rotation_order`, `g = guards_per_slot` (internal DB default `1`), and `d` is days since `rotation_anchor_date`.

A newly added rotating guard with no earlier slot takes the least-loaded free slot in rotation order. A guard who leaves or becomes unavailable (`is_active = false`) is skipped while everyone else keeps their cycle position, which may leave a slot uncovered (SHF-7).

### 3.3 Fixed guards (BR-2)

A guard with a fixed slot is placed in that slot every night. Fixed guards do not take a rotation position and are ignored by the cycle rules above. Slots that have at least one fixed guard are skipped by the rotating cycle unless every slot at the place has a fixed guard, so rotating guards cycle only across the remaining unfixed slots.

### 3.4 Manual overrides (BR-3)

A coordinator or GA may change the guards of any future shift (replace someone who is unavailable, add a second guard, etc.) and, for that night only, its start and end time (for example a longer shift when guards are short). Such a shift is flagged `manual`. Regeneration MUST NEVER overwrite or delete a manual shift, and it creates no second shift for a slot and night that already has one. Generation creates a shift for every slot every night, even when no guard is assigned, so the coordinator can fill it.

### 3.5 Duty resolution (BR-4)

A guard is 'on duty' at instant `t` for a place if a shift exists with `start_at <= t < end_at` and the guard is assigned to it. The 'next shift' is the earliest shift with `start_at > t`. If several shifts overlap, all their guards are on duty.

### 3.6 Example

Place with slots 03:00–05:00, 05:00–07:00, 07:00–09:00, rotating guards A & D together on Slot 1 today, B on Slot 2, C on Slot 3:

| Night | 03:00–05:00 | 05:00–07:00 | 07:00–09:00 |
| --- | --- | --- | --- |
| 0 (Today) | A, D | B | C |
| 1 | C | A, D | B |
| 2 | B | C | A, D |

This matches the real practice: 'if Abebe and Kebede are together on 05:00 tonight, tomorrow both are at 07:00 together, then it cycles'.

## 4. Functional Requirements

### 4.1 Authentication (AUTH)

- AUTH-1 (P1): Users log in with phone number and password. The app maps the normalized phone number to an internal email (`<digits>@rond.local`) for Supabase Auth. Users never see this email.
- AUTH-2 (P1): The session is persisted securely. After the first login, the app MUST open and show cached data with no network.
- AUTH-3 (P1): There is no self-registration. Only a GA can create users. Accounts are created only by an authorized user through the `create-user` Edge Function, which verifies the caller's role server-side.
- AUTH-4 (P1): A GA can reset any user's password. A user can change their own password while online.
- AUTH-5 (P1): Basic-phone guards have a user record with no auth account (`auth_user_id` is null).
- AUTH-6 (P1): Logout clears the session and the local snapshot.

### 4.2 Places (PLC)

- PLC-1 (P1): GA can create, rename and delete places (accessible from both the Manage dashboard and an 'Add place' action on the Places tab). Deleting requires confirmation and cascades to the place's slots, memberships, shifts and place announcements. In Manage, places are listed cleanly and tapping a place opens its management hub (Schedule, Members, announcements, and an Updates card when there are unseen schedule changes). Rotation is opened from the Schedule header menu, not from the hub. Rename and delete live in the hub header's three-dot menu (GA only).
- PLC-2 (P1): GA or the place's coordinator can add, reorder and edit the place's watch slots (start and end times) and `rotation_anchor_date`. (`guards_per_slot` remains defaulted to `1` in storage and is not exposed in the slot form.)
- PLC-3 (P1): GA assigns coordinators by setting the coordinator flag on a membership.

### 4.3 Users and members (USR, MEM)

- USR-1 (P1): GA can create, edit and deactivate users (first name, last name, phone, smartphone flag, GA flag). Only a GA can create users; coordinators cannot. Text names (user first/last/full names and place names) are normalized to one consistent lowercase format when persisted to the database and rendered in Title Case in the UI. When creating a smartphone user, an initial predictable password is generated from their first name and phone number (`<firstNameLower><trailingDigits>`, at least 6 characters) and shown to the GA. A GA can also grant or revoke the GA flag of any user, and at least one GA MUST always exist. Phone numbers are normalized and unique. Turning a user off (`is_active = false`, Unavailable) excludes them from pickers and future rotation generation while keeping their existing shifts rendered in a muted dormant style until edited. The Users list groups users by place, and users with no membership appear last under 'No place' (ACC-2).
- MEM-1 (P1): GA or the place's coordinator can add or remove existing users as members of that place and set `is_guard`, `rotation_order` and `fixed_slot_id`. The Add member screen has two filters — 'No place' (users with no membership anywhere) and 'In another place' (users who belong to another place, added with 'Move here') — plus a name search.
- MEM-2 (P1): A member may be coordinator only, guard only, or both. `rotation_order` and `fixed_slot_id` apply only when `is_guard` is true.
- MEM-3 (P1): Only a GA can assign or remove the coordinator flag. Coordinators and admins are not permanent: roles can be changed at any time. Removal takes effect on the server immediately and on a device at its next sync, and the person keeps their guard status and shifts unless the GA changes those too.

### 4.4 Rotation generation (ROT)

- ROT-1 (P1): GA or coordinator sets up rotation in two steps — `1. Watch slots` (start and end times) and `2. Today's shifts` (assigning active guards to today's slots, optionally marking fixed guards, with a live 3-day preview showing co-assigned guards rotating forward together) — then presses 'Preview & Generate' to create shifts from today through today + 30 days using BR-1, BR-1b and BR-2. Today's shift assignments MUST be defined (either in Step 2 or from existing shifts) before generating. Before anything is saved, the app shows a full preview highlighting changed shifts and any uncovered periods so the user confirms or goes back. Generation starts from the current moment, so an in-progress shift is never changed, and inactive (`is_active = false`) guards are excluded from newly generated assignments.
- ROT-2 (P1): Generation replaces existing `generated` shifts in that range and leaves `manual` shifts untouched (BR-3).
- ROT-3 (P1): Generation is deterministic and implemented as a pure domain function with no I/O (see Section 9).
- ROT-4 (P1): Generation requires network, since results are saved to the backend.

### 4.5 Shift management (SHF)

- SHF-1 (P1): GA or coordinator can view a place's schedule by date (stepping day-by-day or jumping via the date-picker calendar). The night uses a vertical timeline: time labels and durations on the left, one card per shift listing its guards; a shift without a guard shows 'No guard' in red. The header three-dot menu offers Rotation and Create next 30 nights.
- SHF-2 (P1): GA or coordinator edits one night in a single vertical timeline (default 12:00 to 12:00) with a draggable handle between consecutive shifts and tappable time labels for the night's start and end. Moving a boundary grows the shift above and shrinks the shift below, so the night stays contiguous with no gaps or overlaps; times snap to 5 minutes and no shift may be shorter than 30 minutes. Each card lists its guards (up to 3, with avatar and name) and a delete action. Adding or deleting a shift re-divides the whole night equally. Saving sets `source = manual`, updating the slot cleanly without duplicating shifts, and asks whether the change applies to this night only or to this night and coming nights. The header menu offers 'Reset this night' (SHF-6).
- SHF-3 (P1): Shifts may have one or several guards.
- SHF-4 (P1): Shifts that have already ended are read-only.
- SHF-5 (P1): All edit controls are disabled when offline, with a message such as 'Connect to edit'.
- SHF-6 (P2): A coordinator can reset a manual shift back to the generated assignment.
- SHF-11 (P1): Adding or deleting a shift in the night editor re-divides the night equally across the remaining shifts, and the editor never allows a shift shorter than 30 minutes.

* SHF-8 (P1): A GA or coordinator can assign any active guard in the system to a shift, including a guard who belongs to another place. The Add guard picker lists the place's own members first, then a 'From another place' option. The assigned guard sees the shift under My shifts with the place name and gets the alarm, and shows on that place's screens with the place they belong to.
* SHF-9 (P1): When a guard would be on duty at two places at overlapping times, the app warns before saving. Saving is still allowed.
* SHF-10 (P1): Removing a guard from a place, or marking a user unavailable (`is_active = false`), first shows how many upcoming shifts they have. Those shifts stay assigned until changed (rendered in dormant/unavailable style), and the guard appears in the affected-guards reminder with a Call button.

- SHF-7 (P1): When a GA or coordinator views or generates a place's schedule, the app MUST warn them about every future/active period in the next 30 days, within nights that have scheduled shifts and within the place's configured slot windows (preserving intentional breaks between non-contiguous slots and suppressing false warnings on ungenerated empty nights), in which no guard is on duty. This covers a shift with no guard and gaps created by shortening or moving a shift. The warning shows the date and the uncovered time range and opens the affected shift for editing. Overlapping shifts are allowed (both guards are on duty) and produce no warning.

### 4.6 Duty lookup (DUT)

- DUT-1 (P1): On app launch, all users (guards, coordinators, and General Admins) open on the home screen (`/places`). The home screen lists all places (each showing guards currently on duty under BR-4; unavailable guards remain visible in muted dormant style). For any user with guard shifts, the home screen opens above the all-places list with a personal watch summary showing their upcoming shifts, today's companions with one-tap Call buttons, and guards working the same watch window at other places for today/tonight only.
- DUT-2 (P1): The place detail screen shows: guards on duty now (name, phone, Call button), the next shift (time, guards, Call buttons), and the place's announcements. Unavailable guards still on active/upcoming shifts render in muted/strikethrough dormant style with an `'Unavailable'` badge.
- DUT-3 (P1): If nobody is on duty during scheduled watch hours, show 'No guard on duty' and the next shift; during daytime or scheduled breaks outside configured slots, show 'Off duty' and the next shift.
- DUT-4 (P1): All of the above works offline from the local snapshot, using the phone's current time. The screen MUST refresh at shift boundaries without user action.

### 4.7 Calling (CAL)

- CAL-1 (P1): Every guard name with a phone number has a Call button that opens the phone's dialer with the number pre-filled (`tel:` link). The user presses dial.
- CAL-2 (P1): On the place detail screen, every guard listed under the next shift has an inline Call button so anyone can reach them directly if they have not responded to their alarm.

### 4.8 Affected guards (AFF)

- AFF-1 (P1): After a coordinator or GA saves a shift edit, runs Generate, or marks a user unavailable / removes a member who has upcoming shifts, the app shows a list of affected guards. Multiple shift changes for the same guard are grouped so **each affected guard appears only once**, summarizing all changed dates/shifts on their row with one Call button.
- AFF-2 (P1): The list is a reminder only. It is not stored, has no status, and has no 'informed' marking. Closing it discards it.
- AFF-3 (P1): The list is computed by comparing assignments before and after the change (pure domain function).

### 4.9 Alarms (ALM)

- ALM-1 (P1): For each logged-in guard, the app schedules a local alarm before each of their upcoming shifts within the next 7 days. Default lead time is 10 minutes; the guard can choose another value from 5 minutes upward (e.g. 5, 10, 15, 30, 45, 60 minutes).
- ALM-2 (P1): Alarms are exact and local, so they ring with no network. The app MUST request any required permissions (exact alarms, notifications) and provide a short setup guide for battery-optimization settings.
- ALM-3 (P1): After every successful sync, and after device reboot, the app cancels and recreates all its alarms from the current snapshot.
- ALM-4 (P1): A guard can turn alarms on or off globally and per shift.
- ALM-5 (P1): Alarm text shows the place name and shift start time.
- ALM-6 (P1): Basic-phone guards receive no alarms. They are informed by phone call (AFF, CAL).

### 4.10 Announcements (ANN)

- ANN-1 (P1): GA can post, edit and delete announcements to all places or to any single place.
- ANN-2 (P1): A coordinator can post, edit and delete announcements for their own place only.
- ANN-3 (P1): Guards can read all-place announcements and place announcements (all synced). The News tab has a 'My place' / 'All places' switch; 'All places' is grouped by place, with announcements sent to everyone first under 'Everyone', and newest first inside each group. Text only: title (max 100 characters) and body (max 2,000).
- ANN-4 (P2): Pinned announcements.

### 4.11 My schedule (MYS)

- MYS-1 (P1): A guard sees their own upcoming shifts across all places, co-assigned companions on each shift (with dormant styling if unavailable), inline alarm lead-time controls, and the alarm toggle for each shift.

### 4.12 Synchronization (SYN)

- SYN-1 (P1): Sync downloads a complete snapshot (places, slots, memberships, users, shifts within \[today - 1 day, today + 30 days\], shift guards, announcements) and replaces the local copy in one atomic transaction. Full replacement is deliberate: it removes any need for delete tracking.
- SYN-2 (P1): Sync runs on app start, when connectivity returns while the app is open, and on pull-to-refresh. There is no background sync.
- SYN-3 (P1): If sync fails, the previous snapshot is kept unchanged.
- SYN-4 (P1): The UI always shows a 'last synced' timestamp and an offline indicator.
- SYN-5 (P1): After a successful online edit, the app re-syncs so the editor sees the saved state.

### 4.13 Updates (UPD)

- UPD-1 (P1): Schedule and guard availability changes are surfaced in-app (there are no push notifications, Section 1.2). After each sync the app compares the new snapshot with the previous one and records future shifts that were added, removed, or moved in time, assignments newly made to the signed-in guard, and availability changes made by other members of managed places. Coordinators and GAs see place changes from the place hub's Updates card and the Manage tab dot; guards see their own shift changes in My Shifts and the schedule-change badge. Updates are available after the relevant device syncs. The place Updates list shows the newest first, with a New chip on unseen items and a 'Mark all as seen' action.
- UPD-2 (P1): A guard's own affected shifts stay marked on My shifts (tab dot and New chip), independently of the coordinator's place updates. Seen state is stored locally per device; the change list is rebuilt from the next successful sync.

## 5. Data Requirements

All primary keys are UUIDs. All tables have `created_at` and `updated_at`. Times are `timestamptz` (UTC).

| Table | Fields |
| --- | --- |
| users | id, auth\_user\_id (nullable, unique), first\_name, last\_name, name (full canonical lowercase kept in sync via trigger), phone (unique, normalized), is\_general\_admin, has\_smartphone, is\_active |
| places | id, name (lowercase normalized via trigger), guards\_per\_slot (internal default 1), rotation\_anchor\_date |
| place\_slots | id, place\_id, position, start\_time, start\_day\_offset (0 or 1), duration\_minutes |
| memberships | id, place\_id, user\_id, is\_coordinator, is\_guard, rotation\_order (nullable), fixed\_slot\_id (nullable, FK place\_slots); unique (place\_id, user\_id) |
| shifts | id, place\_id, slot\_id (nullable), night\_date (nullable), start\_at, end\_at, source ('generated' or 'manual'); unique (slot\_id, night\_date) |
| shift\_guards | shift\_id, user\_id; primary key (shift\_id, user\_id) |
| announcements | id, place\_id (null = all places), title, body, created\_by |
| shift\_changes (local only) | id, shift\_id, place\_id, place\_name, kind ('added', 'removed', 'changed'), old\_start\_at, old\_end\_at, new\_start\_at, new\_end\_at, detected\_at, seen, for\_me |

Also `app_settings`: a single row holding `time_zone`, the community's IANA time zone name (A-1). Only a GA can change it.

Constraints: `end_at > start_at`; `fixed_slot_id` must belong to the same place; `rotation_order` unique per place among rotating guards. Database triggers (`users_sync_names`, `places_normalize_name`) enforce lowercase normalization on write.

Local SQLite (Drift `schemaVersion = 8`) mirrors these tables (read-only snapshot) plus `sync_states` (last synced timestamp), `pending_availabilities`, and `shift_changes`. Local `alarm_settings` (default `lead_minutes = 10`) are stored locally per device.

## 6. Permissions Matrix

Enforced on the server with row-level security. Client-side checks only hide controls and never replace server enforcement.

| Action | GA | Coordinator (own place) | Guard |
| --- | --- | --- | --- |
| Read all data (places, shifts, users, announcements) | Yes | Yes | Yes |
| Create, rename, delete place | Yes | No | No |
| Edit slots and rotation settings | Yes | Yes | No |
| Add or remove members, set guard flag, order, fixed slot | Yes | Yes | No |
| Set coordinator flag | Yes | No | No |
| Create or edit users, reset passwords | Yes | No | No |
| Generate or edit shifts | Yes | Yes | No |
| Post announcement to all places | Yes | No | No |
| Post announcement to a place | Yes | Yes | No |
| See and clear place schedule updates | Yes | Yes | No |
| Own alarm settings | Yes | Yes | Yes (local) |

The GA has every capability in every place. Only a GA can create users and reset passwords. A user who is both GA and guard has no reduced rights. On the client, role capabilities and initial route decisions MUST go through one centralized capability policy (`Permissions`) and declarative guard widget (`RoleGate`), never duplicated role-flag checks scattered across widgets.

## 7. External Interfaces

- **User interface:** Android Material design, portrait, usable one-handed, readable at night (dark theme SHOULD be supported). English is the shipped language; full string externalization/localization is not yet implemented and remains future work.
- **Phone dialer:** via `tel:` URI.
- **OS alarm and notification APIs:** exact alarms and local notifications, rescheduled on boot.
- **Supabase:** REST (PostgREST) and Auth through the official Dart client with the anonymous key only. The service-role key MUST NOT appear in the app. The `create-user` and password-reset Edge Functions hold the privileged key server-side.

## 8. Non-Functional Requirements

- NFR-OFF-1: With no network, all read screens (home, place detail, my schedule, announcements) MUST work from the snapshot.
- NFR-PERF-1: Home and place detail render from local data in under 300 ms on a low-end Android phone.
- NFR-PERF-2: A full sync of the sizing in A-2 completes in under 10 seconds on a slow mobile connection.
- NFR-SEC-1: Row-level security is enabled on every table; no table is readable or writable by unauthenticated users.
- NFR-SEC-2: Session tokens are stored in secure storage. Passwords have at least 6 characters.
- NFR-SEC-3: Phone numbers are visible only to authenticated users.
- NFR-REL-1: A scheduled job SHOULD run a trivial database query at least every 3 days to avoid free-tier inactivity pausing.
- NFR-REL-2: A documented procedure for periodic manual database export (backup) MUST exist, since the free tier has no daily backups.
- NFR-USE-1: Core flows (find who is on duty, call them) take at most 2 taps from the home screen. NFR-USE-2 (P1): all times are shown in 12-hour format with AM or PM (for example 5:00 AM) and are produced by one formatting component, so another clock style can be added later without changing any screen.
- NFR-MNT-1: See Section 9.
- NFR-COST-1: The system MUST run within free tiers. No paid service (SMS, push) is required.

## 9. Architecture and Development Constraints

This section is part of the requirements. Every contribution MUST comply.

### 9.1 Technology

- Flutter (stable channel), Dart with sound null safety, Android target.
- Backend: Supabase (PostgreSQL, Auth, RLS, Edge Functions in TypeScript). Schema and policies live in versioned SQL migrations in the repository.
- Local storage: SQLite through Drift.
- Alarms: local notification/alarm plugin with exact-alarm support.

### 9.2 Clean Architecture

Feature-first structure (`auth`, `places`, `schedule`, `members`, `announcements`, `alarms`, `sync`, `settings`; administrative screens fold into `places`, `members`, and `settings` rather than a separate `admin` feature). Each feature has three layers and strict subdirectories:

```text
lib/
  app/                             # router, shell, composition root (di/)
  core/                            # Clock, ConnectivityMonitor, CommunityTime, Result/Failure, Drift DB, theme, shared widgets
  features/<feature>/
    data/
      datasources/                 # remote (Supabase) + local (Drift) data sources
      models/                      # DTOs, JSON/row serializers & mappers
      repositories/                # repository implementations
    domain/                        # pure Dart, one class per file
      entities/                    # immutable entities, value objects, domain services, Permissions
      repositories/                # abstract repository contracts
      usecases/                    # single-responsibility application interactors
    presentation/
      blocs/                       # full Bloc<Event, State> modules (event, state, bloc files)
      pages/                       # route-level screens
      widgets/                     # feature-local reusable UI components + RoleGate
```

Rules:

- Dependencies point inward only: presentation -> domain <- data.
- `domain` MUST NOT import Flutter, Drift, Supabase or any plugin. New domain concepts SHOULD have one primary class per file; small, tightly coupled value objects may share a file where that improves discoverability.
- Repository interfaces live in `domain/repositories/`; implementations live in `data/repositories/`. Data models (DTOs, DB rows) are mapped to entities at the `data` boundary.
- Presentation interacts only with BLoCs/use cases, never directly with repositories or data sources (`get_it` resolves BLoCs at route/screen boundaries; widgets never call `sl<UseCase>()` directly).
- Business logic is pure and injectable. At minimum these are standalone domain components: `RotationGenerator` (BR-1 to BR-3), `DutyResolver` (BR-4), `Permissions` (Section 6), `WatchGuardHome` (DUT-1), `AffectedGuardsCalculator` (AFF-3), `AlarmPlanner` (ALM-1), and `NameCasing` (USR-1).
- Current time is obtained only through an injected `Clock`, never `DateTime.now()` directly, so time-dependent logic is testable.
- State management uses full `Bloc<Event, State>` (`flutter_bloc`, no Cubits); events, states, and BLoCs live under `presentation/blocs/` only.

### 9.3 Test-Driven Development

- Every requirement is implemented test-first: write a failing test (red), make it pass with the simplest code (green), then refactor.
- Test pyramid: `test/` is organized by layer and feature (unit tests for domain entities/use cases with mocked repositories, data/repository tests with mocked data sources and in-memory Drift, BLoC tests via `bloc_test`, widget tests for screens and routing guards), plus SQL security tests. A dedicated `integration_test/` suite is not currently present.
- Test names or comments reference requirement IDs (e.g. `ROT-2`).
- Database security is tested too: RLS policies are covered by SQL tests (e.g. pgTAP via the Supabase CLI), including a test that a coordinator cannot edit another place and a guard cannot edit anything.
- Engineering targets: keep `flutter analyze` clean, format changed Dart files, and add focused tests for behavior changes. Coverage goals (95% in `domain`, 80% overall excluding generated files) are not currently enforced by repository CI.
- A change is Done only when: tests are written first and pass, analysis is clean, the requirement ID is traceable, and this SRS is updated if behavior or architecture constraints changed.

### 9.4 Rules for coding agents

- Do not add features outside this SRS. If a requirement is ambiguous or missing, list it under Section 12 or ask the product owner.
- Do not reintroduce out-of-scope items (Section 2.5).
- Never place business rules in widgets or SQL-only logic that the domain tests cannot cover, except RLS policies, which are tested in SQL.

## 10. Acceptance Scenarios

1. **Duty lookup:** Given place P has a shift 05:00 to 07:00 with guard X, when the clock is 06:00, then P's card and detail show X with a Call button; at 07:00 X no longer shows as on duty.
2. **Offline view:** Given a synced phone with no network, when the app opens, then home, place detail and call buttons work, and 'last synced' shows the old time.
3. **Offline edit blocked:** Given no network, when a coordinator opens a shift, then edit controls are disabled with 'Connect to edit'.
4. **Rotation:** Given the example in 3.6, when Generate runs for nights 0 to 2, then the assignments equal the table.
5. **Fixed guard:** Given guard F has fixed slot 03:00 and guards A and B rotate across 05:00 and 07:00, when Generate runs, then F stays in 03:00 every night while A and B cycle between 05:00 and 07:00, skipping 03:00.
6. **Manual survives:** Given a manual shift on night 5, when Generate runs again, then that shift is unchanged.
7. **Affected guards:** Given Y replaces X on a shift, when the coordinator saves, then the affected list shows X and Y with Call buttons and nothing is persisted.
8. **Permissions:** Given a coordinator of place P, when they try to edit a shift of place Q, then the server rejects it; a GA can edit both.
9. **Alarms:** Given a guard with a shift tomorrow at 05:00 and a 30-minute lead, when sync completes, then a local alarm exists for 04:30; after a schedule change and re-sync it moves accordingly.
10. **Basic-phone guard:** Given a guard without a smartphone is assigned to a shift, then they appear in schedules and lookups with their number, and no alarm is created for them.

11) **Longer shift:** Given a night with too few guards, when the coordinator extends one shift from 05:00-07:00 to 05:00-08:00 and saves, then that shift is saved as manual with the new end time, Generate does not change it, and the next shift starting at 07:00 overlaps it without a warning.
12) **Coverage gap:** Given the coordinator shortens the 05:00-07:00 shift to end at 06:30 and no other shift covers 06:30-07:00, then the app warns about uncovered time from 06:30 to 07:00 on that date.

13. **Rotation continues:** Given Sara, Daniel and Hana rotate through 3 slots and Sara leaves, when the coordinator generates, then Daniel and Hana each move one slot later than their slot on the previous night, the preview shows the change, and the freed slot is flagged as uncovered.
14. **Guard from another place:** Given Dawit belongs to Market, when the North Gate coordinator adds him to a North Gate shift, then he appears in that shift with his home place shown, sees it under My shifts with the place name, and gets the alarm.
15. **Double booking:** Given Dawit is on duty at Market 05:00-07:00, when a coordinator adds him to a North Gate shift at 05:00-07:00, then the app warns before saving, and saving is still allowed.
16. **Removal warning:** Given Daniel has 4 upcoming shifts, when a coordinator removes him from the place, then the app shows that count first, the shifts stay assigned, and Daniel appears in the affected-guards list with a Call button.
17. **Paired rotation from today's shifts:** Given Abebe and Kebede are assigned together to Slot 1 today (`06:00 PM - 10:00 PM`), when Generate runs, both move together to Slot 2 tomorrow and continue cycling in tandem.
18. **Unavailable dormant guard:** Given Abebe has upcoming shifts and GA marks him Unavailable (`is_active = false`), his existing shifts remain visible in muted/strikethrough dormant style with `'Unavailable'`, the affected-guards reminder lists him if he has upcoming shifts, and future rotations and guard pickers exclude him.
19. **Guard home summary:** Given Abebe watches Place A tonight alongside Dawit while Mulugeta works the matching watch at Place B tonight, opening the home tab shows Abebe's shift, Dawit as his companion with a Call button, and Mulugeta under other places on that watch today only.
20. **Deduplicated affected guards:** Given Generate or an edit modifies 3 shifts for Abebe, the affected-guards reminder shows Abebe once with a summary of his changed shifts and one Call button.
21. **Predictable initial password & consistent casing:** Given GA creates a smartphone user `abebe` `kebede` with phone `0911223344`, stored DB text is lowercase, the UI renders `Abebe Kebede`, and the initial password defaults to `abebe3344`.

## 11. Release Plan

1. **R1:** Login, snapshot sync, home, place detail, Call buttons (solves the core problem).
2. **R2:** Members, rotation settings, Generate, shift editing, affected-guards list.
3. **R3:** Alarms and My schedule.
4. **R4:** Announcements.
5. **R5:** GA screens (places, users), hardening, backup runbook, keep-alive job.

## 12. Open Issues

1. **Time zone:** Resolved: one community time zone, stored as a server setting and used by all devices (see A-1).
2. **Coordinator creating users:** Resolved: only the GA creates users and resets passwords; coordinators cannot add guards.
3. **Language(s):** Resolved: English only at launch; strings are externalized for later languages.
4. **Minimum Android version and distribution** Resolved: Android 8.0 (API 26) or newer; direct APK now, possibly Play Store later (see 2.3).
5. **Understaffed rotation:** Resolved: the app warns the coordinator about any unstaffed shift (SHF-7).
6. **Visibility of phone numbers:** Resolved: all authenticated users can see all members' numbers (assumption A-3).
7. **Past shifts:** Resolved: past shifts are read-only (SHF-4), enforced on the server.
8. **Sizing assumptions** in A-2 are accepted as design targets.
9. **Resolved: the app is named Rond.**

Open issue 10. **Per-night shift times:** slot durations already vary (3.1). Resolved: a coordinator can change the start and end time of any single night's shift (SHF-2), and the app warns about uncovered time (SHF-7).

Open issue 11. **Time and calendar display:** partly resolved: most guards read 12-hour time, so the app shows times like 5:00 AM (NFR-USE-2). Decided: 12-hour is the default for now. Later (P2): a per-user clock style setting for 24-hour time and for the local time convention some guards use. The local convention still needs to be described before it is designed.
