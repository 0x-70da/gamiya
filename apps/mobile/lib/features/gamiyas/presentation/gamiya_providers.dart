import 'package:gamiya/core/supabase/supabase_client_provider.dart';
import 'package:gamiya/features/gamiyas/data/supabase_gamiya_data_source.dart';
import 'package:gamiya/features/gamiyas/data/supabase_gamiya_repository.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'gamiya_providers.g.dart';

/// Provides the repository used by gamiya screens.
@Riverpod(keepAlive: true)
GamiyaRepository gamiyaRepository(Ref ref) => SupabaseGamiyaRepository(
  SupabaseGamiyaDataSource(ref.watch(supabaseClientProvider)),
);

/// Loads the groups joined by the authenticated user.
@riverpod
Future<List<Gamiya>> myGamiyas(Ref ref) =>
    ref.watch(gamiyaRepositoryProvider).listMyGamiyas();

/// Loads one visible group.
@riverpod
Future<Gamiya> gamiyaById(Ref ref, String gamiyaId) =>
    ref.watch(gamiyaRepositoryProvider).getGamiya(gamiyaId);

/// Streams the live member list; Riverpod disposes the stream when unused.
@riverpod
Stream<List<GamiyaMember>> gamiyaMembers(Ref ref, String gamiyaId) =>
    ref.watch(gamiyaRepositoryProvider).watchMembers(gamiyaId);

/// Streams the generated schedule for one visible gamiya (live via Realtime).
@riverpod
Stream<List<GamiyaRound>> gamiyaSchedule(Ref ref, String gamiyaId) =>
    ref.watch(gamiyaRepositoryProvider).watchSchedule(gamiyaId);

/// Runs RPC mutations and invalidates affected read providers.
@riverpod
class GamiyaActions extends _$GamiyaActions {
  @override
  bool build() => false;

  /// Creates a draft group.
  Future<String> createGamiya(GamiyaDraftInput input) => _run(() async {
    final id = await ref.read(gamiyaRepositoryProvider).createGamiya(input);
    ref.invalidate(myGamiyasProvider);
    return id;
  });

  /// Creates an invite code.
  Future<String> createInvite(String gamiyaId) =>
      _run(() => ref.read(gamiyaRepositoryProvider).createInvite(gamiyaId));

  /// Joins a gamiya with an invite code.
  Future<String> joinGamiya(String code) => _run(() async {
    final id = await ref.read(gamiyaRepositoryProvider).joinGamiya(code);
    ref
      ..invalidate(myGamiyasProvider)
      ..invalidate(gamiyaByIdProvider(id));
    return id;
  });

  /// Leaves a draft and refreshes the group list.
  Future<void> leaveGamiya(String gamiyaId) => _run(() async {
    await ref.read(gamiyaRepositoryProvider).leaveGamiya(gamiyaId);
    ref
      ..invalidate(myGamiyasProvider)
      ..invalidate(gamiyaByIdProvider(gamiyaId))
      ..invalidate(gamiyaMembersProvider(gamiyaId));
  });

  /// Removes a member and refreshes the live member list.
  Future<void> removeMember(String gamiyaId, String userId) => _run(() async {
    await ref.read(gamiyaRepositoryProvider).removeMember(gamiyaId, userId);
    ref
      ..invalidate(gamiyaByIdProvider(gamiyaId))
      ..invalidate(gamiyaMembersProvider(gamiyaId));
  });

  /// Cancels a draft and refreshes its visible group state.
  Future<void> cancelGamiya(String gamiyaId) => _run(() async {
    await ref.read(gamiyaRepositoryProvider).cancelGamiya(gamiyaId);
    ref
      ..invalidate(myGamiyasProvider)
      ..invalidate(gamiyaByIdProvider(gamiyaId));
  });

  /// Saves the organizer's exact manual payout ordering.
  Future<void> reorderPayout(String gamiyaId, List<String> userIds) => _run(
    () async {
      await ref.read(gamiyaRepositoryProvider).reorderPayout(gamiyaId, userIds);
      ref.invalidate(gamiyaMembersProvider(gamiyaId));
    },
  );

  /// Starts a gamiya and refreshes the group and its schedule.
  Future<void> startGamiya(String gamiyaId) => _run(() async {
    await ref.read(gamiyaRepositoryProvider).startGamiya(gamiyaId);
    ref
      ..invalidate(myGamiyasProvider)
      ..invalidate(gamiyaByIdProvider(gamiyaId))
      ..invalidate(gamiyaMembersProvider(gamiyaId))
      ..invalidate(gamiyaScheduleProvider(gamiyaId));
  });

  Future<T> _run<T>(Future<T> Function() action) async {
    state = true;
    try {
      return await action();
    } finally {
      state = false;
    }
  }
}
