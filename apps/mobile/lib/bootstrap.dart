import 'package:gamiya/app.dart';
import 'package:gamiya/core/config/app_config.dart';
import 'package:gamiya/core/supabase/supabase_bootstrap.dart';

/// Validates configuration, initializes Supabase, and returns the app widget.
///
/// Shared by `main()` and the integration test so both exercise the real
/// startup path (fail-fast config + real Supabase client).
Future<GamiyaApp> createGamiyaApp({AppConfig? config}) async {
  final appConfig = config ?? AppConfig.fromEnvironment();
  await initializeSupabase(appConfig);
  return const GamiyaApp();
}
