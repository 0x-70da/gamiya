// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gamiya_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the repository used by gamiya screens.

@ProviderFor(gamiyaRepository)
final gamiyaRepositoryProvider = GamiyaRepositoryProvider._();

/// Provides the repository used by gamiya screens.

final class GamiyaRepositoryProvider
    extends
        $FunctionalProvider<
          GamiyaRepository,
          GamiyaRepository,
          GamiyaRepository
        >
    with $Provider<GamiyaRepository> {
  /// Provides the repository used by gamiya screens.
  GamiyaRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'gamiyaRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$gamiyaRepositoryHash();

  @$internal
  @override
  $ProviderElement<GamiyaRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GamiyaRepository create(Ref ref) {
    return gamiyaRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GamiyaRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GamiyaRepository>(value),
    );
  }
}

String _$gamiyaRepositoryHash() => r'd6dd76f8d75872bb5571ca1bc350cb23677b5c6f';

/// Loads the groups joined by the authenticated user.

@ProviderFor(myGamiyas)
final myGamiyasProvider = MyGamiyasProvider._();

/// Loads the groups joined by the authenticated user.

final class MyGamiyasProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Gamiya>>,
          List<Gamiya>,
          FutureOr<List<Gamiya>>
        >
    with $FutureModifier<List<Gamiya>>, $FutureProvider<List<Gamiya>> {
  /// Loads the groups joined by the authenticated user.
  MyGamiyasProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myGamiyasProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myGamiyasHash();

  @$internal
  @override
  $FutureProviderElement<List<Gamiya>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Gamiya>> create(Ref ref) {
    return myGamiyas(ref);
  }
}

String _$myGamiyasHash() => r'0ba314726d00062e60bd2ac6a9dd15818b188996';

/// Loads one visible group.

@ProviderFor(gamiyaById)
final gamiyaByIdProvider = GamiyaByIdFamily._();

/// Loads one visible group.

final class GamiyaByIdProvider
    extends $FunctionalProvider<AsyncValue<Gamiya>, Gamiya, FutureOr<Gamiya>>
    with $FutureModifier<Gamiya>, $FutureProvider<Gamiya> {
  /// Loads one visible group.
  GamiyaByIdProvider._({
    required GamiyaByIdFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'gamiyaByIdProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$gamiyaByIdHash();

  @override
  String toString() {
    return r'gamiyaByIdProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Gamiya> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Gamiya> create(Ref ref) {
    final argument = this.argument as String;
    return gamiyaById(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GamiyaByIdProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$gamiyaByIdHash() => r'0edd4362ab5d17eea98a4fd524525af35ba47c73';

/// Loads one visible group.

final class GamiyaByIdFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Gamiya>, String> {
  GamiyaByIdFamily._()
    : super(
        retry: null,
        name: r'gamiyaByIdProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Loads one visible group.

  GamiyaByIdProvider call(String gamiyaId) =>
      GamiyaByIdProvider._(argument: gamiyaId, from: this);

  @override
  String toString() => r'gamiyaByIdProvider';
}

/// Streams the live member list; Riverpod disposes the stream when unused.

@ProviderFor(gamiyaMembers)
final gamiyaMembersProvider = GamiyaMembersFamily._();

/// Streams the live member list; Riverpod disposes the stream when unused.

final class GamiyaMembersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<GamiyaMember>>,
          List<GamiyaMember>,
          Stream<List<GamiyaMember>>
        >
    with
        $FutureModifier<List<GamiyaMember>>,
        $StreamProvider<List<GamiyaMember>> {
  /// Streams the live member list; Riverpod disposes the stream when unused.
  GamiyaMembersProvider._({
    required GamiyaMembersFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'gamiyaMembersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$gamiyaMembersHash();

  @override
  String toString() {
    return r'gamiyaMembersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<GamiyaMember>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<GamiyaMember>> create(Ref ref) {
    final argument = this.argument as String;
    return gamiyaMembers(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GamiyaMembersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$gamiyaMembersHash() => r'b293648cce2014c54db3640685c3b545644dc687';

/// Streams the live member list; Riverpod disposes the stream when unused.

final class GamiyaMembersFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<GamiyaMember>>, String> {
  GamiyaMembersFamily._()
    : super(
        retry: null,
        name: r'gamiyaMembersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Streams the live member list; Riverpod disposes the stream when unused.

  GamiyaMembersProvider call(String gamiyaId) =>
      GamiyaMembersProvider._(argument: gamiyaId, from: this);

  @override
  String toString() => r'gamiyaMembersProvider';
}

/// Streams the generated schedule for one visible gamiya (live via Realtime).

@ProviderFor(gamiyaSchedule)
final gamiyaScheduleProvider = GamiyaScheduleFamily._();

/// Streams the generated schedule for one visible gamiya (live via Realtime).

final class GamiyaScheduleProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<GamiyaRound>>,
          List<GamiyaRound>,
          Stream<List<GamiyaRound>>
        >
    with
        $FutureModifier<List<GamiyaRound>>,
        $StreamProvider<List<GamiyaRound>> {
  /// Streams the generated schedule for one visible gamiya (live via Realtime).
  GamiyaScheduleProvider._({
    required GamiyaScheduleFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'gamiyaScheduleProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$gamiyaScheduleHash();

  @override
  String toString() {
    return r'gamiyaScheduleProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<GamiyaRound>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<GamiyaRound>> create(Ref ref) {
    final argument = this.argument as String;
    return gamiyaSchedule(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GamiyaScheduleProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$gamiyaScheduleHash() => r'36718a4ffe2f515ec4f1e875403134ed861999d6';

/// Streams the generated schedule for one visible gamiya (live via Realtime).

final class GamiyaScheduleFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<GamiyaRound>>, String> {
  GamiyaScheduleFamily._()
    : super(
        retry: null,
        name: r'gamiyaScheduleProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Streams the generated schedule for one visible gamiya (live via Realtime).

  GamiyaScheduleProvider call(String gamiyaId) =>
      GamiyaScheduleProvider._(argument: gamiyaId, from: this);

  @override
  String toString() => r'gamiyaScheduleProvider';
}

/// Runs RPC mutations and invalidates affected read providers.

@ProviderFor(GamiyaActions)
final gamiyaActionsProvider = GamiyaActionsProvider._();

/// Runs RPC mutations and invalidates affected read providers.
final class GamiyaActionsProvider
    extends $NotifierProvider<GamiyaActions, bool> {
  /// Runs RPC mutations and invalidates affected read providers.
  GamiyaActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'gamiyaActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$gamiyaActionsHash();

  @$internal
  @override
  GamiyaActions create() => GamiyaActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$gamiyaActionsHash() => r'a1d50e4e9677a9d889ede5ba2b12e80c3aa1e75a';

/// Runs RPC mutations and invalidates affected read providers.

abstract class _$GamiyaActions extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
