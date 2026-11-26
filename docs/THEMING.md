# Theming: change the look in one place

| I want to change | Edit this | Where |
|---|---|---|
| The main color (buttons, tabs, highlights) | `AppPalette.primary` (ONE line) | `lib/core/theme/app_palette.dart` |
| Success / warning / danger colors | `AppPalette.success`, `warning`, `danger` | same file |
| Background, card, border, text colors | `AppPalette.background`, `surface`, `outline`, `textPrimary`, `textMuted` | same file |
| Spacing between things | `AppSpacing` | `lib/core/theme/app_tokens.dart` |
| Corner roundness | `AppRadius` | same file |
| Button and tap-target size, page padding, max width | `AppSizes` | same file |
| Font sizes | `AppFont` | same file |
| Anything about how a widget type looks everywhere | the matching theme in `buildAppTheme()` | `lib/core/theme/app_theme.dart` |

Text drawn on top of a color (for example on the primary button) is chosen automatically to stay readable, so
changing `primary` to a light or a dark color needs no other edit.

## Rules for screens
- Never write a color such as `Color(0xFF...)` or `Colors.red` in a screen. Use `context.scheme.primary`,
  `context.colors.tone(Tone.danger)`, or a shared widget (`StatusChip`, `InfoBanner`, `AppCard`).
- Never write a bare number for padding, radius or font size. Use `AppSpacing`, `AppRadius`, `AppSizes`, `AppFont`
  or the `Gap` widget.
- Build screens from `AppPage` and the widgets in `lib/core/widgets/` so every screen looks the same.
- A button placed inside a Row needs a finite width: use `TextButton`, or give the button a `minimumSize` with width 0.
