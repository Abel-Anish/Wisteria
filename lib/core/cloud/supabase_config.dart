/// Client configuration for Wisteria Cloud (Supabase) integration.
///
/// Public default values (`SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`) are
/// bundled so `flutter run -d windows` works out of the box with no external
/// configuration file. Developers may optionally override them at build time
/// via `--dart-define` or `--dart-define-from-file=config/supabase.local.json`:
/// ```json
/// {
///   "SUPABASE_URL": "https://<project-ref>.supabase.co",
///   "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_..."
/// }
/// ```
/// Never embed `service_role`, `sb_secret_`, or database passwords in the
/// Flutter application. If configuration is invalid or offline, Wisteria
/// continues running completely offline.
class SupabaseConfig {
  /// Default public Supabase project URL for Wisteria Cloud.
  static const String defaultUrl = 'https://xcyezpnlnrixqtqjqfvb.supabase.co';

  /// Default public Supabase publishable key for Wisteria Cloud.
  static const String defaultPublishableKey =
      'sb_publishable_6kezImMCN_teSNsmxwEJnQ_moUcyVyZ';

  final String url;
  final String publishableKey;
  final bool usedLegacyAnonKey;

  const SupabaseConfig({
    required this.url,
    required this.publishableKey,
    this.usedLegacyAnonKey = false,
  });

  static const String _envUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envPublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const String _envAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Resolves configuration from compile-time `--dart-define` values, falling
  /// back to the bundled public defaults when omitted or empty.
  factory SupabaseConfig.fromEnvironment() {
    final envUrl = _envUrl.trim();
    final envPublishableKey = _envPublishableKey.trim();
    final envAnonKey = _envAnonKey.trim();

    final hasEnvPublishable = envPublishableKey.isNotEmpty;
    final hasEnvAnon = !hasEnvPublishable && envAnonKey.isNotEmpty;

    final url = envUrl.isNotEmpty ? envUrl : defaultUrl;
    final key = hasEnvPublishable
        ? envPublishableKey
        : (hasEnvAnon ? envAnonKey : defaultPublishableKey);

    return SupabaseConfig(
      url: url,
      publishableKey: key,
      usedLegacyAnonKey: hasEnvAnon,
    );
  }

  /// Returns `null` when valid, or a credential-free user-facing diagnostic
  /// explaining why cloud auth is disabled while offline mode stays available.
  String? get unavailableReason {
    final hasUrl = url.isNotEmpty;
    final hasKey = publishableKey.isNotEmpty;
    if (!hasUrl && !hasKey) {
      return 'Cloud configuration is missing: SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY are empty. Verify defaults or pass --dart-define-from-file=config/supabase.local.json. Offline mode remains fully available.';
    }
    if (!hasUrl) {
      return 'Cloud configuration is incomplete: SUPABASE_URL is missing or empty. Offline mode remains fully available.';
    }
    if (!hasKey) {
      return 'Cloud configuration is incomplete: SUPABASE_PUBLISHABLE_KEY (or legacy SUPABASE_ANON_KEY) is missing or empty. Offline mode remains fully available.';
    }
    if (url.contains('your-project-ref') ||
        publishableKey.contains('your-publishable-key') ||
        publishableKey.contains('REPLACE_ME')) {
      return 'Cloud configuration contains placeholder values. Update config/supabase.local.json with real project values. Offline mode remains fully available.';
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      return 'SUPABASE_URL is not a valid absolute URL. Offline mode remains fully available.';
    }
    final isLocalHttp =
        uri.scheme == 'http' &&
        (uri.host == 'localhost' || uri.host == '127.0.0.1');
    if (uri.scheme != 'https' && !isLocalHttp) {
      return 'SUPABASE_URL must use HTTPS (only localhost/127.0.0.1 may use HTTP). Offline mode remains fully available.';
    }
    final lowerKey = publishableKey.toLowerCase();
    if (lowerKey.startsWith('sb_secret_') ||
        lowerKey.contains('service_role')) {
      return 'Refused unsafe secret key in client configuration. Use SUPABASE_PUBLISHABLE_KEY only.';
    }
    return null;
  }

  bool get isConfigured => unavailableReason == null;
}
