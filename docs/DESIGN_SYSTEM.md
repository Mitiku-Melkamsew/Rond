# Rond design system

Rule: **pick a step from a scale, never type a raw value in a widget.** Change a scale
in `lib/core/theme/` and every screen follows. Based on Refactoring UI: small constrained
scales, hierarchy from size + weight + colour together, and colour used by role.

## Type (`AppFont`, `AppWeight`, theme text styles)
| Step | px | Weight | Text style | Use |
|---|---|---|---|---|
| hero | 40 | bold, tabular figures | `displayLarge` | the one number that matters (tonight's shift time) |
| display | 32 | bold | `headlineLarge` | tab titles |
| title | 24 | bold | `headlineMedium` | sub-page titles |
| heading | 20 | bold | `titleLarge` | card titles |
| bodyLarge | 16 | semibold / regular | `titleMedium` / `bodyLarge` | names, buttons, row titles |
| body | 14 | semibold / regular | `labelMedium` / `bodyMedium` | secondary lines, labels |
| caption | 12 | semibold / regular | `labelSmall` / `bodySmall` | pill detail, section labels |

Weights: regular (reading), semibold (labels), bold (titles). Nothing else.
De-emphasise with `muted` / `faint` colour first, before shrinking text.

## Colour (`AppPalette` scales, `AppColors` roles)
Every hue has one ladder, 50 (lightest) to 900 (darkest). Screens use **roles**, never hues.

| Role | Hue | Use |
|---|---|---|
| `primary`, `primarySoft`, `primaryBorder` | Cobalt | actions, links, selected, focus, tonight's card |
| `accent`, `accentSoft` | Violet | brand moments only (splash mark, highlights). Never for status |
| `success` | Green | covered, on duty, saved, synced |
| `warning` | Amber | stale data, missing permission, needs attention |
| `danger` | Red | gaps, errors, destructive actions |
| `muted`, `faint` | Slate | `muted` for readable secondary text; `faint` for placeholders and disabled hints only. Neutral surfaces: `background`, `surface`, `surfaceSubtle`, `outline` |

Status uses colour **plus a word or icon**, never colour alone. `Tone` selects a role for
`StatusChip`, `InfoBanner` and tiles.

## Spacing, radius, sizes
Spacing 4, 8, 12, 16, 24, 32, 48 (`AppSpacing`). Radius 8, 12, 16, 22, pill (`AppRadius`).
Touch targets: `AppSizes.minTap` 50 for buttons and fields, `backButton` 48, `pill` 44,
`callChip` 52.

## Shared components
Reuse before adding: `AppPage`, `AppCard`, `StatusChip`, `InfoBanner`, `CallButton`,
`GuardAvatar`, `SectionLabel`, `EmptyState`, `GroupedCard`.
New in this step: `AppBackButton` (rounded, used by `AppPage` on every sub-page),
`SyncPill` + `SyncPresentation` (header sync state, exact last-synced time, stale after 12 h).

## Time on guard screens
`TimeFormatter.time(x, showPeriod: false)` and `CommunityTime.clock(x, showPeriod: false)`
show Ethiopian hours without Morning/Evening/Night. Standard clock always keeps AM/PM.
`standardClock` is used for "last synced" so a bare "4:11" is never ambiguous.
