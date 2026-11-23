/// Build-time configuration. Pass values with --dart-define; never commit secrets.
/// Only the PUBLISHABLE key (sb_publishable_...) belongs here, never a secret key.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const defaultTimeZone = 'Africa/Nairobi'; // East Africa Time, UTC+3
}
