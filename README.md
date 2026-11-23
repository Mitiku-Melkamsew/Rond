# Rond

Rond is an Android app for coordinating a community night watch. It provides
offline access to duty schedules, one-tap dialer links, and tools for
coordinators and general admins.

## Project layout

- `lib/`: Flutter app, organized by feature and Clean Architecture layers.
- `test/`: Dart and Flutter tests.
- `docs/SRS.md`: product requirements and acceptance scenarios.
- `docs/ARCHITECTURE.md`: Flutter architecture and development conventions.
- `docs/design/`: exported screen references.
- `supabase/`: database migrations, Edge Functions, and security tests.

## Prerequisites

- Flutter stable and Dart (use the versions required by `pubspec.yaml`).
- Android SDK and an Android device or emulator (Android 8.0 / API 26 or newer).
- A configured Supabase project for sign-in and live data.

## Install and generate code

From PowerShell at the repository root:

```powershell
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

Drift's generated database file is intentionally not committed.

## Configure and run

Use the Supabase project URL and its publishable key. Never provide a secret or
service-role key to the app.

```powershell
flutter run `
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_YOUR_KEY
```

The backend migrations must be applied and the first general admin must exist
before an account can sign in. See [the backend setup guide](docs/SUPABASE_SETUP.md).

## Validate

```powershell
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

The app is an initial boilerplate: some domain services and screens remain
deliberate stubs. Check the SRS and architecture guide before implementing them.