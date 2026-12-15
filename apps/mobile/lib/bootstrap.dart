import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Widget, runApp;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:gamiya/app.dart';
import 'package:gamiya/core/config/app_config.dart';
import 'package:gamiya/core/supabase/supabase_bootstrap.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Background FCM handler. Must be a top-level function; the OS already
/// displays notification payloads, so there is no UI work to do here.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (message.data.isEmpty) return;
}

/// Validates configuration, initializes Supabase (and Firebase when native
/// config is present), and returns the app widget.
///
/// Shared by `main()` and the integration test so both exercise the real
/// startup path (fail-fast config + real Supabase client).
Future<GamiyaApp> createGamiyaApp({AppConfig? config}) async {
  final appConfig = config ?? AppConfig.fromEnvironment();
  await initializeSupabase(appConfig);
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } on Object catch (error) {
    // No google-services.json / Firebase config: push stays disabled and the
    // app runs normally (in-app notification center still works via Supabase).
    debugPrint('Firebase init skipped: $error');
  }
  return const GamiyaApp();
}

/// Runs [app], enabling Sentry crash reporting when a DSN is configured
/// (empty DSN = disabled, the default for dev/local builds).
Future<void> runGamiyaApp(Widget app, AppConfig config) async {
  final scoped = ProviderScope(child: app);
  void runner() => runApp(scoped);
  if (config.sentryDsn.isEmpty) {
    runner();
    return;
  }
  var launched = false;
  void guardedRunner() {
    if (launched) return;
    launched = true;
    runner();
  }

  try {
    await SentryFlutter.init(
      (options) => options
        ..dsn = config.sentryDsn
        ..sendDefaultPii = false
        ..tracesSampleRate = 0.2,
      appRunner: guardedRunner,
    );
  } on Object catch (error) {
    // A malformed DSN (or a Sentry init failure) must never block launch:
    // crash reporting is optional, the app is not.
    debugPrint('Sentry init skipped: $error');
    guardedRunner();
  }
}
