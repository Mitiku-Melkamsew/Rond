# Rond — UI/UX Review & Upgrade Proposal

| Field | Value |
| --- | --- |
| Document ID | ROND-UX-2026-12-02 |
| Version | 1.0 |
| Date | 2026-12-02 |
| Status | Proposal — for product decision |
| Code reviewed | `8637dbb` (`main`) |
| Scope | All user-facing screens, navigation, copy, interaction, visual system |
| Out of scope | New domain features not in the SRS (called out separately as opportunities) |

---

## 1. Executive summary

Rond already has the hard parts: a coherent domain model, an offline-first snapshot, a consistent design system, and a calm cobalt-and-white visual language. The remaining gap is not craft at the widget level. It is **product focus**: the app still presents its internal structure (places, slots, rotation, generation, sync) more than it presents the three jobs people actually open it to do.

**The verdict:** the visual identity is good and should be kept. The information architecture needs one decisive pass.

Five moves would produce most of the upgrade:

1. **Make the home screen answer one question: “When do I work next, and who is on duty now?”** Rename it *Tonight*, promote the next shift into a single hero that always appears, and make the alarm state actionable.
2. **Turn Manage from a menu into an exception dashboard.** Put places first, surface “needs attention” (gaps, no coordinator, ungenerated nights), and remove duplicate settings and announcement entries.
3. **Collapse two schedule destinations into one.** “Schedule & shifts” and “Default schedule” become one *Schedule* screen with two modes: **Nights** and **Rotation**.
4. **Make alarms one source of truth.** Remove the duplicated global alarm card from My Shifts; keep per-shift switches there and global settings in Account. Add a first-run “Alarms ready” setup moment.
5. **Ship a real night theme.** This is a night-watch app used at 2–4 AM. A white screen is the single biggest UX mismatch in the product. Follow the system theme, with a manual Light/Dark override.

Everything else in this document supports those five moves.

### Design-principles scorecard (current state)

| Principle | Score | One-line reason |
| --- | ---: | --- |
| Simplicity | 3/5 | Clean screens, but duplicate paths for alarms, announcements, and schedule setup. |
| Question assumptions | 2/5 | A GA lands on Places although the SRS says Manage; “More” opens a page called Manage; alarms live in two places. |
| UX before code | 3/5 | Strong domain logic is exposed, but some screens mirror the data model instead of the task. |
| Detail perfection | 4/5 | Excellent tokens, spacing, tap targets, and empty states; a few dead ends and repeated instructions remain. |
| Innovation | 2/5 | No cross-place night view, no alarm-readiness signal, no lock-screen presence. |
| Full-stack integration | 4/5 | Offline-first is real and visible; sync messaging is fragmented across pages. |
| Focus (“say no”) | 2/5 | Too many equally weighted actions on Manage, the place hub, and the schedule screen. |
| Prototype & iterate | 3/5 | Good component system; no evidence of a tested night-shift flow yet. |

---

## 2. What was reviewed, and what changed

- Reviewed the current tree at `8637dbb`, not the audit commit.
- **AUD-01 is fixed:** `schedule_page.dart` now uses `auth is Authenticated && …`.
- **AUD-02 is fixed:** the router now checks `canManagePlace` for `/manage/place/:placeId/*`.
- The design system is consistent: `AppPage`, `AppCard`, `AppTile`, `GroupedCard`, `StatusChip`, `InfoBanner`, `Gap`, and the `AppPalette`/`AppTokens` layer are used throughout.
- `docs/design/` is empty, so this review is code-derived rather than mockup-compared. If visual references exist elsewhere, they should be added before Phase 1.

Two spec/behavior mismatches worth deciding now:

- **GA landing route.** SRS DUT-1 says a General Admin opens on `/manage`; `Permissions.landingRoute` returns `/places` for everyone. Either fix the code or change the SRS. Recommendation: fix the code, and put a prominent *Tonight* link on Manage.
- **Tab labels.** The fourth tab is labelled **More** but opens a page headed **Manage**; the third tab is **News** but the page heading is **Announcements**. Pick one word per destination and use it everywhere.

---

## 3. The design lens

The attached principles are used as tests, not slogans. Each recommendation in this document cites the principle it serves.

| Principle | The Rond test |
| --- | --- |
| **Simplicity** | Can a guard answer “when do I work next?” in one glance, without reading a settings card first? |
| **Question assumptions** | Why does a GA land on Places? Why is the alarm setting in two screens? Why is the schedule split in two? |
| **UX before code** | Design the 3 AM flow first; let the domain model serve it, not shape it. |
| **Detail perfection** | Tabular numerals for times, no dead-end empty states, no banner that repeats the button below it. |
| **Innovation** | Cross-place “Tonight”, alarm readiness, lock-screen presence — useful novelty, not decoration. |
| **Full-stack integration** | The UI tells the truth about offline: what is saved, what is stale, what needs a connection. |
| **Focus (“say no”)** | One compose entry, one alarm home, one schedule destination, one sync component. |
| **Prototype & iterate** | Ship Phase 0 in a week, test with real guards at night, then iterate. |

---

## 4. The three jobs

Rond has three roles, but only three real jobs:

| Role | The job | The moment that matters |
| --- | --- | --- |
| **Guard** | “Tell me when I work, who is with me, and make sure my alarm rings.” | 30 minutes before a watch, half asleep. |
| **Coordinator** | “Show me who is on duty, and let me fix a gap fast.” | A guard calls in sick at 20:00. |
| **General admin** | “Show me what needs attention across all places, and let me manage access.” | Weekly planning, plus emergencies. |

The current app is strongest at the guard’s read-only view and weakest at the coordinator’s “fix it now” moment. That is the priority.

---

## 5. Action inventory by role, priority-sorted

### 5.1 Priority definition

| Priority | Meaning | Design rule |
| --- | --- | --- |
| **P0** | Every shift / safety-critical | Must be reachable in ≤ 2 taps from the landing screen. |
| **P1** | Weekly core work | Must be obvious, but may live one level deep. |
| **P2** | Setup / occasional | Can be behind a secondary action or a settings section. |
| **P3** | Rare / administrative | Can be buried in a menu. |

Frequency is the expected use by that role, not by all users. Urgency is the cost of not finding it quickly.

### 5.2 Guard

| # | Action | Current location | Frequency | Urgency | Priority |
| ---: | --- | --- | --- | --- | --- |
| 1 | Know when and where my next watch is | Home hero; My shifts | Every open | High | **P0** |
| 2 | See who is on duty now and call them | Home place rows; Place detail | Every shift | High | **P0** |
| 3 | Confirm my alarm is on for tonight | Home hero “Alarm off” chip; My shifts | Every shift | High | **P0** |
| 4 | Read announcements | News | Daily | Medium | **P0** |
| 5 | See all my upcoming shifts | My shifts | Weekly | Medium | **P1** |
| 6 | Call the next shift if no one answers | Place detail “Call next shift” | As needed | High | **P1** |
| 7 | See who I am on watch with | Home hero; My shifts | Every shift | Medium | **P1** |
| 8 | Toggle the alarm for one shift | My shifts; Shift detail | As needed | Medium | **P1** |
| 9 | Complete alarm setup (battery, autostart) | Alarm guide | Once, first run | High | **P1** |
| 10 | See guards at other places on my shift | Home “Other places” | Occasional | Low | **P2** |
| 11 | Change alarm lead time | Account; My shifts | Once | Low | **P2** |
| 12 | View a shift’s details | My shifts → Shift detail | Occasional | Low | **P2** |
| 13 | Add an offline alarm until sync | My shifts | Rare | Low | **P3** |
| 14 | Switch Ethiopian clock / calendar | Account | Once | Low | **P3** |
| 15 | Change password | Account | Rare | Medium | **P3** |
| 16 | Log out | Account | Rare | Low | **P3** |

### 5.3 Coordinator (own place)

| # | Action | Current location | Frequency | Urgency | Priority |
| ---: | --- | --- | --- | --- | --- |
| 1 | See who is on duty now and where the gaps are | Home; Place detail; Manage | Every open | High | **P0** |
| 2 | Fix a gap / replace a guard for tonight | Schedule → quick replace sheet | As needed | High | **P0** |
| 3 | Call a guard | Everywhere a guard appears | As needed | High | **P0** |
| 4 | See tonight’s schedule | Manage → place → Schedule | Daily | High | **P0** |
| 5 | See upcoming uncovered periods | Schedule; Place hub | Daily | High | **P1** |
| 6 | Edit a night (guards, times) | Night editor | Weekly | High | **P1** |
| 7 | Generate / refresh the next 30 nights | Schedule; Place hub | Weekly–monthly | Medium | **P1** |
| 8 | Add/remove members; set guard, fixed slot, rotation order | Members | Weekly | Medium | **P1** |
| 9 | Post an announcement to my place | Place hub; News | Weekly | Medium | **P1** |
| 10 | Edit/delete my place’s announcements | News | Occasional | Low | **P2** |
| 11 | Set up default shifts / rotation | Rotation setup | Once / seasonal | Medium | **P2** |
| 12 | Preview and generate | Rotation preview | Monthly | Medium | **P2** |
| 13 | Reset a night to default | Schedule | Occasional | Low | **P2** |
| 14 | View the member list and coordinators | Members | Occasional | Low | **P2** |

### 5.4 General admin (all places + global)

| # | Action | Current location | Frequency | Urgency | Priority |
| ---: | --- | --- | --- | --- | --- |
| 1 | All coordinator P0 actions, across all places | Home; Manage; Schedule | Daily | High | **P0** |
| 2 | See every place’s duty status at a glance | Home | Daily | High | **P0** |
| 3 | Manage any place’s schedule and members | Manage → place hub | Daily | High | **P0** |
| 4 | Create/edit/deactivate users; reset passwords | Manage → Users | Weekly | High | **P1** |
| 5 | Set/remove coordinators | Members | Occasional | High | **P1** |
| 6 | Create/rename/delete places | Manage; Place hub | Occasional | Medium | **P1** |
| 7 | Post an announcement to all places | Manage; News | Weekly | Medium | **P1** |
| 8 | Set the community time zone | Manage → Time zone | Once | High | **P2** |
| 9 | Grant/revoke the GA flag | Users → Edit | Rare | High | **P2** |
| 10 | Add a place | Manage → Add place | Rare | Medium | **P2** |
| 11 | Review all-place announcement history | News | Occasional | Low | **P2** |
| 12 | Account, alarms, display preferences | Account | Occasional | Low | **P3** |

### 5.5 What the inventory reveals

1. **The most frequent actions are operational, but the navigation is administrative.** “Who is on duty?” and “fix a gap” are P0, yet they live behind Manage → place → schedule.
2. **The guard’s P0 alarm check is below a settings card.** My Shifts opens with the alarm configuration block, then the shifts.
3. **The coordinator’s P0 “fix a gap” is three taps deep** and competes with three other bottom actions on the schedule screen.
4. **The same job has multiple homes:** alarms (Account + My Shifts + Shift detail + Manage), announcements (Manage + Place hub + News), schedule setup (Place hub tile + Members page button + Schedule button).
5. **The GA’s landing screen is wrong for the job.** They land on Places, but their P1 work (users, places, coordinators) is in Manage.

---

## 6. Screen-by-screen review

Format: **Current → Problem → Upgrade → Principle**.

### 6.1 Navigation shell (`home_shell.dart`, `router.dart`)

**Current:** Four tabs: Places, My shifts, News, and a manager-only tab labelled **More** with a hamburger icon. The Manage page is headed **Manage**. The account icon appears in the app bar of every tab root.

**Problem:**
- “More” is a junk-drawer label; it hides the most important manager destination.
- A hamburger icon signals a drawer, not a management dashboard.
- The account entry point is inconsistent: present on tab roots, absent on place/schedule screens.
- A GA lands on Places, contrary to SRS DUT-1.

**Upgrade:**
- Rename the fourth tab **Manage** and use an admin/settings icon (e.g. `Icons.tune` or `Icons.admin_panel_settings`).
- Rename the first tab **Tonight** and use a moon/shield icon. The page answers “what is happening tonight?”, not “what places exist?”.
- Make the account entry a small avatar (initials) in the top-right of the three main tabs, and remove the duplicate Account tile from Manage. One identity entry point.
- Change `Permissions.landingRoute` so a GA lands on `/manage`; coordinators and guards land on `/tonight` (`/places` route kept for deep links). Add a **Tonight** shortcut at the top of Manage.
- Consider a subtle dot on the Manage tab when there are uncovered periods. This is the single best “ambient awareness” feature for coordinators.

**Principle:** Question assumptions, focus, detail perfection.

---

### 6.2 Home / Places (`places_page.dart`, `guard_home_section.dart`)

**Current:** Heading “Places”. A blue hero card if the guard has a shift today; otherwise an “My upcoming shifts” list. Then “Other places” / “All places right now” with on-duty guards and call buttons. Empty state says “A general admin adds places in Manage.”

**Problem:**
- The screen is named after the data entity, not the user’s question.
- The hero only appears for *today’s* shift. A guard whose next shift is in three days sees a list, not the answer.
- The “Alarm off” chip is informational but not actionable; the guard cannot fix it from the hero.
- The “Other places” block has an odd `duties.isEmpty` condition and duplicates the place list below.
- The empty-state copy is admin-centric and useless to a guard.
- Managers get no affordance on a place row to jump into management.

**Upgrade:**
- Rename to **Tonight**, with a subtitle: “Tue 2 Dec · 21:40” and the sync state.
- One hero that always shows the **next relevant watch**: on duty now → today → next upcoming. Label the state (“On duty now”, “Starts in 3 h”, “Next watch · Fri 05:00”). Keep the countdown.
- Make the alarm chip tappable: “Alarm on” (amber check) or “Alarm off — turn on” with a one-tap confirm. This is the highest-value micro-interaction in the app.
- Add a small **Alarms ready** / **Alarm setup needed** line with a link to the guide. First-run users should see this before their first shift.
- Unify “Other places” into the main list. Remove the special-case block.
- For managers, add a trailing **Manage** action on each place row (or a long-press), and a chevron. The operational and administrative views should share one list.
- Role-aware empty state: guard → “Ask your coordinator to add you to a place.” Manager → “Add your first place” with a button.

**Principle:** Simplicity, UX before code, focus.

---

### 6.3 Place detail (`place_detail_page.dart`)

**Current:** On-duty guards, next shift, “Call next shift” button, announcements, and a **Manage** text button in the app bar for managers.

**Problem:**
- The “Call next shift” button opens a sheet that repeats the guard list already visible above it.
- The **Manage** entry is a small text button among the sync chip; for a coordinator this is the gateway to their job.
- Announcements are full cards; the page can become long.
- No indication of the place’s next gap for managers.

**Upgrade:**
- Keep the on-duty and next-shift sections; remove the redundant “Call next shift” button. If there is more than one next guard, the existing call buttons are enough; if there is exactly one, make the section header action “Call”.
- For managers, add a clear **Manage this place** primary action at the bottom (or a card), and keep the app-bar action as a secondary.
- Show the latest 1–2 announcements with “See all in News”.
- Add a one-line health strip for managers: “Next gap: Fri 03:00–05:00” or “All covered for 30 nights”.
- Use “Manage place” as the label, not “Manage”.

**Principle:** Simplicity, detail perfection.

---

### 6.4 Manage dashboard (`manage_page.dart`)

**Current:** Role chips → “General admin” section (Users, Time zone, Post announcement) → “Places (n)” with Add place → place rows → “Settings & alarms” (Account, Alarms checklist).

**Problem:**
- The primary job (places and schedules) is below the general-admin settings.
- Role chips (“General admin”, “Coordinator”) expose internal labels and add noise.
- “Post announcement” duplicates News and the place hub.
- “Alarms checklist” duplicates Account, My Shifts, and Shift detail.
- “Account” duplicates the app-bar account icon.
- The page is a menu, not a dashboard; it does not tell a manager what needs attention.

**Upgrade:**
- Reorder: **Needs attention** → **Places** → **People** (GA: Users; coordinator: members via place) → **Settings** (time zone, account, alarm guide).
- Replace role chips with a human summary: “3 places · 12 guards · 1 gap” (or remove entirely).
- Add a **Needs attention** section with exception cards:
  - “North Gate: 3 times with no guard → Fix”
  - “Market Square: no coordinator → Assign”
  - “Depot: next 30 nights not generated → Create”
  This turns Manage into a tool.
- Place rows become health rows: name, guards, coordinator, next gap, and a chevron. Use a warning chip only when something is wrong.
- Remove “Post announcement” and “Alarms checklist” from Manage. Keep “Users”, “Time zone”, and “Account” under a single Settings section.
- Keep “Add place” as a secondary action in the Places header; make the empty state contain the button.

**Principle:** Focus, UX before code, innovation (exception-based management).

---

### 6.5 Place management hub (`manage_place_page.dart`)

**Current:** Summary card (guards, default shifts, coordinator), a conditional info banner, then tiles: Schedule & shifts, Members & guards, Default schedule, Post announcement. A bottom CTA: “Generate next 30 days” or “Set up default schedule”.

**Problem:**
- The bottom CTA is a heavy, infrequent action with top billing; the frequent action is “open the schedule”.
- The info banner repeats the button label (“Tap Generate next 30 days below”).
- “Schedule & shifts” and “Default schedule” are two schedule destinations; users must learn the difference between the live schedule and the default rotation.
- “Post announcement” duplicates News.
- The summary is static; it does not say what needs fixing.

**Upgrade:**
- Make the bottom CTA contextual and urgent:
  - Gaps → **Fix 3 gaps** (opens the schedule at the first gap).
  - No schedule → **Set up schedule**.
  - All covered → no CTA, or **View schedule**.
- Merge “Schedule & shifts” and “Default schedule” into one **Schedule** destination with two tabs: **Nights** and **Rotation**. Remove the second tile.
- Remove the instructional info banner; the CTA and the status chips are enough.
- Keep “Members & guards” and “Post announcement” (or replace the latter with “Announcements” that opens News filtered to the place).
- Add a health line: “Next gap: …”, “Coordinator: …”, “12 guards · 4 shifts”.
- Keep the “Add guard” banner when there are zero guards; it is genuinely useful.

**Principle:** Simplicity, focus, detail perfection.

---

### 6.6 Schedule (`schedule_page.dart`)

**Current:** Date navigation with chevrons and a date picker; a timeline of shifts and gaps; a helper line; an uncovered-periods card; “Edit night”, “Back to default”, and “Generate next 30 days”.

**Problem:**
- Three bottom actions compete; “Edit night” is the frequent one, “Back to default” is rare and risky, “Generate” belongs to rotation.
- The uncovered-periods card uses dense `ListTile`s inside an `AppCard`, inconsistent with the rest of the system.
- No “Today” shortcut when the user has navigated away.
- No visual distinction between generated and manually edited shifts.
- The helper text “Tap a guard to call or replace” appears after the timeline; it should be a one-time hint or a legend.

**Upgrade:**
- Make **Edit night** the single primary action. Move **Reset this night** and **Create next 30 nights** into an overflow menu (or the Rotation tab).
- Add a **Today** button next to the date when the selected night is not today.
- Use `AppTile`/compact rows for the uncovered-periods card; make the whole card tappable.
- Add a small **Edited** badge to manual shifts. Managers need to know what will survive a regeneration.
- Keep the time rail and shift cards; they are the best part of the screen.
- Consider a “next gap” jump: tapping the uncovered card opens the first gap’s shift editor directly.

**Principle:** Focus, detail perfection.

---

### 6.7 Night editor (`night_editor_page.dart`)

**Current:** “Save & rotate coming nights” and “Save this night only” as two bottom actions; add/remove shifts; assign guards.

**Problem:**
- Two primary buttons encode a subtle, high-consequence choice. Users will pick the wrong one.
- The labels are long and similar.
- There is no explanation of what “rotate coming nights” will change.

**Upgrade:**
- Use one **Save** button that opens a small scope sheet:
  - **This night only** (default, recommended)
  - **This night and coming nights** (with a one-line explanation and a count of affected shifts)
- Or keep two buttons but make “This night only” filled and “This and coming nights” outlined, with helper text.
- Show the affected-night count before saving.
- Keep the shift count chips and the guard assignment sheet.

**Principle:** Simplicity, question assumptions.

---

### 6.8 Rotation setup and preview (`rotation_setup_page.dart`, `rotation_preview_page.dart`)

**Current:** “Default schedule” title, two steps (default nightly shifts, today’s shifts), “Preview & generate” CTA, “Sort by time” banner. Preview shows changed shifts and uncovered periods, with Apply/Back.

**Problem:**
- “Default schedule” is internal language; users think of it as “the rotation” or “the usual shifts”.
- The page is long; the two steps are only separated by section labels.
- The disabled CTA does not explain what is missing.
- “Fix here” vs “Tap to put on this shift” is a subtle fixed-vs-rotating distinction that users may miss.

**Upgrade:**
- Rename to **Rotation** (or **Usual shifts**) and use a two-step stepper or segmented control: **1 Shifts** / **2 Tonight’s lineup**.
- When the CTA is disabled, show a one-line reason: “Assign every shift to continue” or “Add at least one guard”.
- Make fixed vs rotating explicit with a short legend: “Fixed = same shift every night. Rotating = moves one shift later each night.”
- Keep the 3-day preview; it is a strong trust-building detail.
- On the preview, make **Apply** the only filled button and **Back** a text button.

**Principle:** UX before code, detail perfection.

---

### 6.9 Members (`members_page.dart`, `add_member_page.dart`)

**Current:** Member cards with chips (Rotation N, Fixed, Coordinator, Unavailable) and a popup menu for move up/down, fixed shift, guard toggle, coordinator toggle, remove. “Add member” bottom CTA; “Default schedule” button at the bottom.

**Problem:**
- Reordering the rotation is a core coordinator task, but it is hidden in a popup menu.
- The “Default schedule” button duplicates the hub tile.
- The popup mixes frequent actions (move) with rare/destructive ones (remove).

**Upgrade:**
- Show rotation order with drag handles or visible up/down buttons; move the rest into overflow.
- Remove the “Default schedule” button; the hub is the single entry.
- Keep the remove confirmation with upcoming-shift count; it is excellent.
- Add a filter for “Guards / Coordinators / Unavailable” when a place is large.
- In Add member, show the selected count in the CTA (already done) and keep the coordinator checkbox GA-only.

**Principle:** UX before code, detail perfection.

---

### 6.10 My shifts (`my_shifts_page.dart`)

**Current:** A large alarm settings card first (global toggle, lead-time dropdown, setup link, turn off), then offline alarms, then shift cards with per-shift alarm switches, then “Add offline alarm”.

**Problem:**
- Settings come before content. The guard opens this screen to see shifts, not to configure alarms.
- Global alarm settings duplicate Account.
- “Add offline alarm” is an advanced feature presented as a full-width primary-looking button.
- Shift cards lack a relative-time label (“Tonight”, “Tomorrow”, “In 3 days”), so scanning is slower.

**Upgrade:**
- Put shifts first. Replace the alarm card with a slim status row: “Alarms on · 10 min before · Change” that opens Account.
- Keep the per-shift switches; they are the right control here.
- Add a relative-time chip to each shift card.
- Move “Add offline alarm” to a text button or overflow.
- Keep the offline-alarms section; it is a genuinely useful offline feature, but label it in plain language: “Saved on this phone”.

**Principle:** Focus, simplicity.

---

### 6.11 Shift detail (`shift_detail_page.dart`)

**Current:** Blue hero with day and time, status, companions, alarm toggle, alarm guide, and a link to an overlapping place.

**Problem:**
- Mostly good. The alarm guide link duplicates Account/My Shifts.
- The page title is the place name; the screen is about the shift.

**Upgrade:**
- Keep the hero. Add “Your shift” as a subtitle or section label.
- Keep the alarm toggle; move the setup guide to a one-line link only when setup is incomplete.
- Keep the overlap warning; it is important.

**Principle:** Detail perfection.

---

### 6.12 News (`news_page.dart`, `new_announcement_page.dart`)

**Current:** Feed of announcement cards with an all-place/place chip and an edit/delete menu for managers. Compose is reachable only from Manage or the place hub.

**Problem:**
- A manager reading News cannot compose from News; they must remember another path.
- Long announcements (up to 2,000 characters) render as a wall of text.
- “News” tab vs “Announcements” heading.
- Two compose entry points (Manage and place hub) with different scopes.

**Upgrade:**
- Add a compose action (“+”) in the News app bar for managers. Use one screen with a scope selector: **All places** (GA only) or a specific place (GA/coordinator).
- Remove the “Post announcement” tiles from Manage and the place hub; keep one compose path.
- Clamp long bodies to 3 lines with “Read more”.
- Group by date or add a “This week / Earlier” divider when the feed grows.
- Standardize the label: **News** everywhere, or **Announcements** everywhere. Recommendation: **News** for the tab and heading; the content type is clear from the cards.

**Principle:** Focus, simplicity.

---

### 6.13 Account (`account_page.dart`)

**Current:** Profile card, Alarms (toggle, lead time, guide), Time & calendar (Ethiopian clock/calendar), Change password, Log out.

**Problem:**
- It is a settings grab bag with no “Security” label.
- It duplicates alarm settings with My Shifts.
- It is the only place for display preferences, which is correct, but the connection to the rest of the app is not explained.

**Upgrade:**
- Keep this as the single home for global alarm settings and display preferences.
- Group into **Alarms**, **Display**, **Security**.
- Add a live preview to the Ethiopian clock row (e.g. “Now: 3:12 Night”).
- Keep Change password and Log out; add a confirmation for logout (already present).
- Add an “About Rond” row with version and a link to the alarm guide; optional.

**Principle:** Simplicity, detail perfection.

---

### 6.14 Users and Add user (`admin_users_page.dart`, `add_user_page.dart`)

**Current:** Search, All/Active/Unavailable filters, user cards with a switch and a popup menu (edit, reset password, mark unavailable). Add user with generated password and copy.

**Problem:**
- The availability switch and the “Mark unavailable” menu item duplicate the same action.
- The row has two competing controls (switch + menu), which increases mis-taps.
- “Admin” chip is internal language; “General admin” is clearer.
- Reset password shows a predicted password; ensure the obscure toggle is obvious.

**Upgrade:**
- Keep the switch; remove “Mark unavailable/available” from the menu.
- Keep “Edit details” and “Reset password” in the menu.
- Rename “Admin” chip to “General admin”.
- Add a count summary above the list (“24 users · 3 unavailable”).
- Consider a “Coordinators” filter when the list grows.

**Principle:** Detail perfection, focus.

---

### 6.15 Login (`login_page.dart`)

**Current:** Wordmark, tagline, phone, password, Log in, “Accounts are created by your admin.”

**Problem:**
- No show/hide password.
- No phone-format hint.
- The brand moment is text-only; it could carry more of the night-watch identity.

**Upgrade:**
- Add a show/hide password toggle.
- Add a hint under the phone field (“09xx xxx xxx”).
- Keep the calm layout; optionally add a subtle moon/night gradient behind the wordmark. Do not add stock imagery.
- Keep the “accounts are created by your admin” line; it prevents support calls.

**Principle:** Detail perfection.

---

### 6.16 Alarm guide (`alarm_guide_page.dart`)

**Current:** Checklist (exact alarms, notifications, battery, autostart), “Send a test alarm”, “Open app settings”.

**Problem:**
- It is buried; the guard only finds it after navigating to Account or My Shifts.
- The copy is technical but necessary.
- There is no clear “you are ready” state.

**Upgrade:**
- Surface it on first run and from the hero’s alarm chip when setup is incomplete.
- Add a completion state: “Alarms are ready on this phone” with a green check.
- Keep the test alarm; make it the final step.
- Use plain-language labels: “Ring at the exact time”, “Show the shift on the lock screen”, “Keep Rond running in the background”.

**Principle:** UX before code, full-stack integration (the UI tells the truth about device permissions).

---

### 6.17 Cross-cutting: sync, offline, loading, empty, errors

**Current:** `SyncChip` in app bars; `OfflineBanner` on some pages; `SkeletonList`; `EmptyState`; snackbars for errors; `ensureOnline` dialogs.

**Problem:**
- Sync messaging is fragmented: a chip here, a banner there, a long sentence on Home (“Tap Sync failed above to retry”).
- Some pages have pull-to-refresh, others do not.
- Offline behavior is correct but not consistently explained.
- Error copy is sometimes technical.

**Upgrade:**
- Build one **SyncStatusBar** component with three states: **Synced · 21:04**, **Syncing…**, **Offline · last synced 21:04** with a **Retry** action. Use it on every root screen and key detail screen.
- Put a single offline banner at the shell level, not on every page. Remove per-page `OfflineBanner` duplication.
- Standardize pull-to-refresh on all read screens.
- Use plain error copy: “Couldn’t refresh. Showing data from 21:04. Retry.”
- Keep skeletons; make sure they match the final layout.

**Principle:** Full-stack integration, simplicity, detail perfection.

---

## 7. The upgrade: target experience

### 7.1 Target information architecture

```
Tonight (home)
├── My next watch (hero, always present)
├── On duty now (all places, call buttons)
├── Other places / same shift
└── Place detail
    ├── Call a guard
    ├── Next shift
    ├── Latest announcements
    └── [Manage this place]  (managers)

My shifts
├── Next watch
├── Upcoming shifts (alarm switch each)
├── Saved on this phone (offline alarms)
└── Shift detail

News
├── Announcements feed
├── Compose (managers; scope selector)
└── Edit / delete (managers)

Manage (managers only)
├── Needs attention (gaps, no coordinator, ungenerated)
├── Places (health rows)
├── People (GA: users)
├── Settings (time zone, account, alarm guide)
└── Place hub
    ├── Schedule (Nights | Rotation)
    ├── Members
    └── Announcements
```

### 7.2 The place hub becomes one destination

Replace the two schedule tiles with one **Schedule** entry:

```
Schedule
├── Nights (default)
│   ├── Date navigation + Today
│   ├── Timeline (shifts and gaps)
│   ├── Edit night (primary)
│   └── Overflow: Reset this night · Create next 30 nights
└── Rotation
    ├── Default shifts
    ├── Tonight’s lineup
    └── Preview & generate
```

This is the single biggest simplification in the proposal. It removes a concept (“default schedule” vs “schedule”) that users should not have to learn.

### 7.3 Manage becomes exception-based

The dashboard should answer “what needs my attention?” before “what can I open?”.

```
Needs attention
┌──────────────────────────────────────────┐
│ North Gate · 3 times with no guard  Fix → │
│ Market Square · no coordinator    Assign →│
│ Depot · next 30 nights not made   Create →│
└──────────────────────────────────────────┘

Places (3)
┌──────────────────────────────────────────┐
│ North Gate     12 guards · 1 gap     →    │
│ Market Square   8 guards · covered    →    │
│ Depot           5 guards · not made   →    │
└──────────────────────────────────────────┘

People
Users (GA only)

Settings
Community time zone · Account · Alarm guide
```

This is the “full-stack integration” principle made visible: the dashboard reflects the actual state of the schedule, not just a list of links.

### 7.4 Alarms become one source of truth

| Where | What lives there |
| --- | --- |
| Account | Global on/off, lead time, display preferences, setup guide |
| My shifts | Per-shift switch; a one-line status row linking to Account |
| Shift detail | Per-shift switch; setup link only when incomplete |
| Home hero | Alarm readiness chip; tap to turn on or open setup |
| Manage | Nothing (remove the duplicate checklist) |

### 7.5 News becomes the one compose path

- Managers see a “+” in the News app bar.
- The compose screen has a scope selector: **All places** (GA only) or a specific place (GA/coordinator).
- Remove “Post announcement” from Manage and the place hub.
- If a place-level shortcut is still desired, make it open News with the place pre-selected, not a second form.

### 7.6 Night mode and the visual system

This is the most important visual upgrade.

**Why:** Rond is used in the dark. A white screen at 3 AM is physically uncomfortable and undermines trust in a night-watch tool. The SRS already says dark theme SHOULD be supported.

**What to build:**
- A `buildAppTheme(Brightness)` that returns light and dark variants from the same tokens.
- Dark palette:
  - Background `#0B1220`
  - Surface `#111A2B`
  - Surface subtle `#162033`
  - Outline `#24324A`
  - Text primary `#E6EAF2`
  - Text muted `#94A3B8`
  - Accent `#5B8DEF` (lighter cobalt for contrast)
  - Success `#4ADE80`
  - Warning `#F59E0B`
  - Danger `#F87171`
- Use borders instead of shadows on dark surfaces.
- `ThemeMode.system` by default, with a **Display** setting: System / Light / Dark.
- Keep the hero card as the brand moment; in dark mode, use a deep navy-to-cobalt gradient or a solid `#16233D` with the accent.
- Test contrast at 4.5:1 for body text and 3:1 for large text.

**Detail-level polish:**
- Use tabular numerals (`FontFeature.tabularFigures`) for all times and countdowns so they do not jitter.
- Reserve cobalt for primary actions and the active tab; reduce the blue icon circles on every Manage tile.
- Give alarms their own semantic color (amber) so “alarm on/off” is scannable independently of “on duty” (green).
- Use a single icon style (Material outlined) and consistent sizes.
- Keep the 50 px minimum tap target; it is already a strength.

### 7.7 Copy and terminology

| Current | Proposed | Why |
| --- | --- | --- |
| Places (tab) | Tonight | Task language, not data language |
| More (tab) | Manage | Matches the page and the job |
| News / Announcements | News | One word everywhere |
| Generate next 30 days | Create next 30 nights | Human language |
| Back to default | Reset this night | Says exactly what happens |
| Default schedule | Rotation | Removes a confusing second schedule concept |
| Uncovered periods | Times with no guard | Plain language |
| Coordinator: X | Run by X | Warmer, shorter |
| General admin (chip) | Remove | Internal role label |
| Call next · 05:00 | Next shift · 05:00 | “Call next” is ambiguous |
| Tap Sync failed above to retry | Couldn’t refresh. Retry | Direct and actionable |
| A general admin adds places in Manage | Ask your coordinator to add you / Add your first place | Role-aware |
| Offline alarms (until next sync) | Saved on this phone | Plain language |
| Shift details | Your shift | Personal |
| Tap Generate next 30 days below | Remove | The button already says it |

Voice: calm, short, human. Use “watch” and “tonight” to reinforce the domain. Avoid “generate”, “sync”, “entity”, “record”, and “slot” in guard-facing copy.

---

## 8. What to say no to

These are the removals and merges that create the most clarity per unit of effort:

1. **Remove the duplicate alarm settings card from My Shifts.** Keep per-shift switches and a link to Account.
2. **Remove “Alarms checklist” from Manage.** It belongs in Account and contextual setup.
3. **Remove “Post announcement” from Manage and the place hub.** One compose entry in News.
4. **Remove the “Default schedule” tile and the “Default schedule” button on Members.** One Schedule destination with a Rotation tab.
5. **Remove “Generate next 30 days” and “Back to default” from the night view.** Move them to the Rotation tab or overflow.
6. **Remove the redundant “Call next shift” button** when the next-shift guard list is already visible.
7. **Remove the role chips on Manage.** Replace with a human summary or nothing.
8. **Remove the decorative blue icon circles on every Manage tile.** Keep icons where they aid recognition.
9. **Remove the instructional info banners that repeat the button label.** The button is the instruction.
10. **Remove per-page offline banners** in favor of one shell-level sync bar.

---

## 9. Prioritized roadmap

### Phase 0 — A week of high-impact, low-risk changes

| Change | Why | Effort | Risk |
| --- | --- | --- | --- |
| Dark theme + Display setting (System/Light/Dark) | Core context mismatch; biggest visual upgrade | M | Low |
| Rename tabs and headings (Tonight, Manage, News); fix icons | Removes immediate confusion | S | Low |
| GA lands on Manage; add Tonight shortcut | Matches SRS and the GA job | S | Low |
| Remove duplicate alarm card from My Shifts; shifts first | Content before settings | S | Low |
| One SyncStatusBar + shell-level offline banner | Consistent offline truth | M | Low |
| “Today” button in Schedule | Small but high-frequency | S | Low |
| Show/hide password + phone hint on Login | Usability basics | S | Low |
| Copy pass (table in §7.7) | Clarity at low cost | S | Low |

### Phase 1 — Two to three weeks: the structural pass

| Change | Why | Effort | Risk |
| --- | --- | --- | --- |
| Tonight home: always-present next-watch hero, actionable alarm chip, unified place list | Answers the guard’s P0 question | M | Medium |
| Manage: Needs attention section, places first, remove duplicates | Turns a menu into a dashboard | M | Medium |
| Place hub: contextual CTA, one Schedule destination | Removes a concept and a tap | M | Medium |
| Schedule: single primary action, overflow for reset/generate, Edited badge | Focus on the cockpit | M | Medium |
| News: compose action, scope selector, line clamp | One clear compose path | S–M | Low |
| Members: visible reorder controls | Core coordinator task | M | Low |

### Phase 2 — Two to four weeks: the experience upgrades

| Change | Why | Effort | Risk |
| --- | --- | --- | --- |
| Night editor: one Save with a scope sheet | Prevents a costly wrong choice | M | Medium |
| Rotation setup: stepper/tabs + disabled reason | Reduces a long, dense screen | M | Medium |
| Alarm readiness onboarding + test alarm flow | Protects the core value | M | Medium |
| Cross-place “Tonight” timeline for managers | The killer coordination view | L | Medium |
| Manage tab badge for gaps | Ambient awareness | S–M | Low |
| Shift detail and My shifts relative-time chips | Faster scanning | S | Low |

### Phase 3 — Future opportunities (require product approval)

- Lock-screen / home-screen widget showing tonight’s watch.
- “Call the next guard” escalation flow with a simple sequence.
- Custom typeface for display sizes (brand polish).
- Haptics for alarm toggles and save actions.
- Announcement read state / unread badge (needs local read tracking; not in SRS).
- OLED “dim” theme variant for extreme night use.

---

## 10. Success metrics and validation

### Metrics

| Metric | Target |
| --- | --- |
| Time to answer “who is on duty now?” | < 5 seconds |
| Time to fix a gap | < 30 seconds |
| Alarm setup completion (guards, first session) | > 80% |
| Shifts with alarms on | > 90% |
| Coordinator weekly active use | > 70% |
| Task success rate in moderated tests | > 90% |
| SUS score | > 80 |
| Crash-free sessions | > 99.5% |

### Validation plan

Test with 5 guards, 3 coordinators, and 2 general admins. Use a 30-minute moderated session with these tasks:

1. “Find who is on duty at North Gate right now and call them.”
2. “Turn on your alarm for tonight.”
3. “Fix the gap on Friday.”
4. “Post a notice to your place.”
5. “Find next week’s schedule.”

Measure time, taps, errors, and confidence (1–5). Prototype Phase 0 in Flutter, test at night, and iterate before Phase 1.

---

## 11. Open decisions

1. **GA landing:** Manage (recommended, matches SRS) or Tonight?
2. **Tab naming:** Tonight vs Home; News vs Announcements. Recommendation: Tonight + News.
3. **Dark mode behavior:** follow system only, or System/Light/Dark? Recommendation: all three, default System.
4. **Announcement compose:** one News entry with a scope selector (recommended) or keep a place-level shortcut?
5. **Cross-place Tonight view:** is this in scope for the next release, or a later extension? It is the strongest innovation opportunity but needs SRS approval.
6. **Schedule reset/generate placement:** Rotation tab (recommended) or schedule overflow?

---

## 12. Appendix: action-to-screen map (target)

| Screen | Guard | Coordinator | General admin |
| --- | --- | --- | --- |
| Tonight | Next watch, on-duty calls, alarm status, news preview | Same + gap awareness | Same + all-place health |
| Place detail | On-duty, next shift, calls, announcements | Same + Manage this place | Same + Manage this place |
| My shifts | Upcoming shifts, per-shift alarms, saved alarms | Same (if guard) | Same (if guard) |
| News | Read | Read + compose own place | Read + compose all/place |
| Manage | — | Needs attention, places, settings | Needs attention, places, users, time zone, settings |
| Place hub | — | Schedule, members, announcements | Schedule, members, announcements, rename/delete |
| Schedule | Read-only | Nights, rotation, fix gaps | Same, all places |
| Account | Alarms, display, security | Same | Same |
| Users | — | — | Create/edit/deactivate, reset password, GA flag |
| Alarm guide | Setup + test | Setup + test | Setup + test |

---

*This document is a proposal. No UI code has been changed. The next step is to agree on Phase 0 and Phase 1, then implement and test the night-shift flow with real users.*
