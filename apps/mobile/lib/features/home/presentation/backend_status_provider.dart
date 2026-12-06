import 'package:gamiya/core/supabase/supabase_client_provider.dart';
import 'package:gamiya/features/home/data/supabase_backend_status_repository.dart';
import 'package:gamiya/features/home/domain/backend_status_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'backend_status_provider.g.dart';

/// Provides the repository used by the home screen.
@Riverpod(keepAlive: true)
BackendStatusRepository backendStatusRepository(Ref ref) =>
    SupabaseBackendStatusRepository(ref.watch(supabaseClientProvider));

/// Result of the `ping` healthcheck. Watched by the home screen.
@riverpod
Future<void> backendStatus(Ref ref) =>
    ref.watch(backendStatusRepositoryProvider).ping();
