import 'package:gamiya/core/config/app_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Initializes the global Supabase client from the validated app config.
///
/// Must run once before the first widget is built. Tests that do not need a
/// backend bypass this and override the data providers instead.
///
/// The SDK's built-in URI session detection is disabled: the app owns deep
/// link handling (exact-scheme filtering + PKCE code exchange) so a
/// confirmation code is exchanged exactly once.
Future<void> initializeSupabase(AppConfig config) => Supabase.initialize(
  url: config.supabaseUrl,
  publishableKey: config.publishableKey,
  authOptions: const FlutterAuthClientOptions(detectSessionInUri: false),
);
