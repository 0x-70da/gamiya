// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'contribution_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the contribution repository used by contribution screens.

@ProviderFor(contributionRepository)
final contributionRepositoryProvider = ContributionRepositoryProvider._();

/// Provides the contribution repository used by contribution screens.

final class ContributionRepositoryProvider
    extends
        $FunctionalProvider<
          ContributionRepository,
          ContributionRepository,
          ContributionRepository
        >
    with $Provider<ContributionRepository> {
  /// Provides the contribution repository used by contribution screens.
  ContributionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contributionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contributionRepositoryHash();

  @$internal
  @override
  $ProviderElement<ContributionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ContributionRepository create(Ref ref) {
    return contributionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ContributionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ContributionRepository>(value),
    );
  }
}

String _$contributionRepositoryHash() =>
    r'1a34b5d4bc50681a852ce292fffb946ecb67020b';

/// Streams the contributions for one round, live via Realtime.

@ProviderFor(roundContributions)
final roundContributionsProvider = RoundContributionsFamily._();

/// Streams the contributions for one round, live via Realtime.

final class RoundContributionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Contribution>>,
          List<Contribution>,
          Stream<List<Contribution>>
        >
    with
        $FutureModifier<List<Contribution>>,
        $StreamProvider<List<Contribution>> {
  /// Streams the contributions for one round, live via Realtime.
  RoundContributionsProvider._({
    required RoundContributionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'roundContributionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$roundContributionsHash();

  @override
  String toString() {
    return r'roundContributionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Contribution>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Contribution>> create(Ref ref) {
    final argument = this.argument as String;
    return roundContributions(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RoundContributionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$roundContributionsHash() =>
    r'd13f8e7a4f1c4532a3ca558f958a3ce2342145bb';

/// Streams the contributions for one round, live via Realtime.

final class RoundContributionsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Contribution>>, String> {
  RoundContributionsFamily._()
    : super(
        retry: null,
        name: r'roundContributionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Streams the contributions for one round, live via Realtime.

  RoundContributionsProvider call(String roundId) =>
      RoundContributionsProvider._(argument: roundId, from: this);

  @override
  String toString() => r'roundContributionsProvider';
}

/// Loads the signed-in user's unpaid dues across all gamiyas.

@ProviderFor(myDues)
final myDuesProvider = MyDuesProvider._();

/// Loads the signed-in user's unpaid dues across all gamiyas.

final class MyDuesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Contribution>>,
          List<Contribution>,
          FutureOr<List<Contribution>>
        >
    with
        $FutureModifier<List<Contribution>>,
        $FutureProvider<List<Contribution>> {
  /// Loads the signed-in user's unpaid dues across all gamiyas.
  MyDuesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myDuesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myDuesHash();

  @$internal
  @override
  $FutureProviderElement<List<Contribution>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Contribution>> create(Ref ref) {
    return myDues(ref);
  }
}

String _$myDuesHash() => r'963a02da2ccb2c1217827e427031ce295502ddba';
