// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transparency_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the transparency repository.

@ProviderFor(transparencyRepository)
final transparencyRepositoryProvider = TransparencyRepositoryProvider._();

/// Provides the transparency repository.

final class TransparencyRepositoryProvider
    extends
        $FunctionalProvider<
          TransparencyRepository,
          TransparencyRepository,
          TransparencyRepository
        >
    with $Provider<TransparencyRepository> {
  /// Provides the transparency repository.
  TransparencyRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'transparencyRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$transparencyRepositoryHash();

  @$internal
  @override
  $ProviderElement<TransparencyRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TransparencyRepository create(Ref ref) {
    return transparencyRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TransparencyRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TransparencyRepository>(value),
    );
  }
}

String _$transparencyRepositoryHash() =>
    r'1d67a1ef3a38de773588b269de4edd27b4f78f53';

/// Paginated activity feed for one gamiya (keyset cursor held in state).

@ProviderFor(ActivityFeed)
final activityFeedProvider = ActivityFeedFamily._();

/// Paginated activity feed for one gamiya (keyset cursor held in state).
final class ActivityFeedProvider
    extends $AsyncNotifierProvider<ActivityFeed, List<ActivityFeedItem>> {
  /// Paginated activity feed for one gamiya (keyset cursor held in state).
  ActivityFeedProvider._({
    required ActivityFeedFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'activityFeedProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$activityFeedHash();

  @override
  String toString() {
    return r'activityFeedProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ActivityFeed create() => ActivityFeed();

  @override
  bool operator ==(Object other) {
    return other is ActivityFeedProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$activityFeedHash() => r'f4e0c745a87a2e643a7bde62499c4988d9065e3f';

/// Paginated activity feed for one gamiya (keyset cursor held in state).

final class ActivityFeedFamily extends $Family
    with
        $ClassFamilyOverride<
          ActivityFeed,
          AsyncValue<List<ActivityFeedItem>>,
          List<ActivityFeedItem>,
          FutureOr<List<ActivityFeedItem>>,
          String
        > {
  ActivityFeedFamily._()
    : super(
        retry: null,
        name: r'activityFeedProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Paginated activity feed for one gamiya (keyset cursor held in state).

  ActivityFeedProvider call(String gamiyaId) =>
      ActivityFeedProvider._(argument: gamiyaId, from: this);

  @override
  String toString() => r'activityFeedProvider';
}

/// Paginated activity feed for one gamiya (keyset cursor held in state).

abstract class _$ActivityFeed extends $AsyncNotifier<List<ActivityFeedItem>> {
  late final _$args = ref.$arg as String;
  String get gamiyaId => _$args;

  FutureOr<List<ActivityFeedItem>> build(String gamiyaId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<List<ActivityFeedItem>>, List<ActivityFeedItem>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<ActivityFeedItem>>,
                List<ActivityFeedItem>
              >,
              AsyncValue<List<ActivityFeedItem>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Loads per-member statement totals for one gamiya.

@ProviderFor(memberStatement)
final memberStatementProvider = MemberStatementFamily._();

/// Loads per-member statement totals for one gamiya.

final class MemberStatementProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MemberStatementRow>>,
          List<MemberStatementRow>,
          FutureOr<List<MemberStatementRow>>
        >
    with
        $FutureModifier<List<MemberStatementRow>>,
        $FutureProvider<List<MemberStatementRow>> {
  /// Loads per-member statement totals for one gamiya.
  MemberStatementProvider._({
    required MemberStatementFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'memberStatementProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$memberStatementHash();

  @override
  String toString() {
    return r'memberStatementProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<MemberStatementRow>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MemberStatementRow>> create(Ref ref) {
    final argument = this.argument as String;
    return memberStatement(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MemberStatementProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$memberStatementHash() => r'8b8ba2656f3f30fabe0b711917f35e36c98db9d3';

/// Loads per-member statement totals for one gamiya.

final class MemberStatementFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<MemberStatementRow>>, String> {
  MemberStatementFamily._()
    : super(
        retry: null,
        name: r'memberStatementProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Loads per-member statement totals for one gamiya.

  MemberStatementProvider call(String gamiyaId) =>
      MemberStatementProvider._(argument: gamiyaId, from: this);

  @override
  String toString() => r'memberStatementProvider';
}

/// Loads the full ledger export for one gamiya (organizer only upstream).

@ProviderFor(ledgerExport)
final ledgerExportProvider = LedgerExportFamily._();

/// Loads the full ledger export for one gamiya (organizer only upstream).

final class LedgerExportProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LedgerRow>>,
          List<LedgerRow>,
          FutureOr<List<LedgerRow>>
        >
    with $FutureModifier<List<LedgerRow>>, $FutureProvider<List<LedgerRow>> {
  /// Loads the full ledger export for one gamiya (organizer only upstream).
  LedgerExportProvider._({
    required LedgerExportFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'ledgerExportProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$ledgerExportHash();

  @override
  String toString() {
    return r'ledgerExportProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<LedgerRow>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<LedgerRow>> create(Ref ref) {
    final argument = this.argument as String;
    return ledgerExport(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LedgerExportProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$ledgerExportHash() => r'a26168cbb8faf768604cde5563ced50089ba9533';

/// Loads the full ledger export for one gamiya (organizer only upstream).

final class LedgerExportFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<LedgerRow>>, String> {
  LedgerExportFamily._()
    : super(
        retry: null,
        name: r'ledgerExportProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Loads the full ledger export for one gamiya (organizer only upstream).

  LedgerExportProvider call(String gamiyaId) =>
      LedgerExportProvider._(argument: gamiyaId, from: this);

  @override
  String toString() => r'ledgerExportProvider';
}
