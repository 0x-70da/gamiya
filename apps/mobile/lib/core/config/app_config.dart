/// Compile-time configuration for the Gamiya app.
///
/// Values are injected with `--dart-define` (see `scripts/dart-defines.sh`) and
/// validated eagerly so a misconfigured build fails fast with a clear message.
/// Only public Supabase values are allowed here; the secret/service-role key
/// must never be passed to the mobile app.
class AppConfig {
  const new _({
    required this.supabaseUrl,
    required this.publishableKey,
    this.sentryDsn = '',
    this.privacyPolicyUrl = '',
  });

  /// Reads the configuration from the compile-time environment.
  ///
  /// Throws [AppConfigException] when a required value is missing or invalid.
  factory fromEnvironment() => AppConfig.parse(
    supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
    publishableKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  /// Validates and normalizes explicit values.
  ///
  /// Throws [AppConfigException] when a required value is missing or invalid.
  factory parse({
    required String supabaseUrl,
    required String publishableKey,
    String? sentryDsn,
    String? privacyPolicyUrl,
  }) {
    final url = supabaseUrl.trim();
    if (url.isEmpty) {
      throw const AppConfigException(
        'SUPABASE_URL is missing. Build with '
        '--dart-define=SUPABASE_URL=... (see scripts/dart-defines.sh).',
      );
    }

    final uri = Uri.tryParse(url);
    final hasValidScheme =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
    if (!hasValidScheme || uri.host.isEmpty) {
      throw AppConfigException(
        'SUPABASE_URL must be an absolute http(s) URL, got "$url".',
      );
    }

    final key = publishableKey.trim();
    if (key.isEmpty) {
      throw const AppConfigException(
        'SUPABASE_PUBLISHABLE_KEY is missing. Build with '
        '--dart-define=SUPABASE_PUBLISHABLE_KEY=... '
        '(see scripts/dart-defines.sh).',
      );
    }
    if (key.startsWith('sb_secret_')) {
      throw const AppConfigException(
        'SUPABASE_PUBLISHABLE_KEY looks like a secret key. Use the public '
        'publishable/anon key; the secret key must never reach the app.',
      );
    }

    return AppConfig._(
      supabaseUrl: url,
      publishableKey: key,
      sentryDsn: (sentryDsn ?? const String.fromEnvironment('SENTRY_DSN'))
          .trim(),
      privacyPolicyUrl:
          (privacyPolicyUrl ??
                  const String.fromEnvironment('PRIVACY_POLICY_URL'))
              .trim(),
    );
  }

  /// Base URL of the Supabase API.
  final String supabaseUrl;

  /// Public publishable (or anon) key used by the Supabase client.
  final String publishableKey;

  /// Optional Sentry DSN. Empty disables crash reporting.
  final String sentryDsn;

  /// Optional public privacy-policy URL shown in Profile. Empty hides the link.
  final String privacyPolicyUrl;

  @override
  String toString() =>
      'AppConfig(supabaseUrl: $supabaseUrl, publishableKey: <redacted>)';
}

/// Thrown when the app is built without a valid public configuration.
class AppConfigException implements Exception {
  const new(this.message);

  /// Human-readable explanation of what is missing or invalid.
  final String message;

  @override
  String toString() => 'AppConfigException: $message';
}
