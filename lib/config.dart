/// Supabase bağlantı bilgileri. Anon (publishable) anahtar herkese açıktır;
/// gizli service_role anahtarı ASLA uygulamaya konmaz.
/// Farklı ortam için: --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://oiwdmanoiyzpldacwxvn.supabase.co',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_kpIY_-tAXFUJH9HkxFHeQg_yU2xptxY',
  );
}
