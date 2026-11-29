/// Application configuration for Supabase connection.
///
/// Supports overriding via `--dart-define=SUPABASE_URL=...` and
/// `--dart-define=SUPABASE_ANON_KEY=...` while keeping the demo project
/// credentials as defaults so the task builds and runs out-of-the-box.
abstract final class AppConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://hwvbhxekpmnkkirilmya.supabase.co',
  );

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_hOKPNF_6cZaTTDfRPNnDww_0zj0xYbm',
  );
}
