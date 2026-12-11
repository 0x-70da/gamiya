import 'package:gamiya/core/supabase/supabase_client_provider.dart';
import 'package:gamiya/features/contributions/data/supabase_contribution_repository.dart';
import 'package:gamiya/features/contributions/domain/contribution.dart';
import 'package:gamiya/features/contributions/domain/contribution_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'contribution_providers.g.dart';

/// Provides the contribution repository used by contribution screens.
@Riverpod(keepAlive: true)
ContributionRepository contributionRepository(Ref ref) =>
    SupabaseContributionRepository(ref.watch(supabaseClientProvider));

/// Streams the contributions for one round, live via Realtime.
@riverpod
Stream<List<Contribution>> roundContributions(Ref ref, String roundId) =>
    ref.watch(contributionRepositoryProvider).watchRound(roundId);

/// Loads the signed-in user's unpaid dues across all gamiyas.
@riverpod
Future<List<Contribution>> myDues(Ref ref) =>
    ref.watch(contributionRepositoryProvider).myDues();
