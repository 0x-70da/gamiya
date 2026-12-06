// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'backend_status_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the repository used by the home screen.

@ProviderFor(backendStatusRepository)
final backendStatusRepositoryProvider = BackendStatusRepositoryProvider._();

/// Provides the repository used by the home screen.

final class BackendStatusRepositoryProvider
    extends
        $FunctionalProvider<
          BackendStatusRepository,
          BackendStatusRepository,
          BackendStatusRepository
        >
    with $Provider<BackendStatusRepository> {
  /// Provides the repository used by the home screen.
  BackendStatusRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backendStatusRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backendStatusRepositoryHash();

  @$internal
  @override
  $ProviderElement<BackendStatusRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackendStatusRepository create(Ref ref) {
    return backendStatusRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackendStatusRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackendStatusRepository>(value),
    );
  }
}

String _$backendStatusRepositoryHash() =>
    r'aef8609840cae75af004924608922f80a77505a4';

/// Result of the `ping` healthcheck. Watched by the home screen.

@ProviderFor(backendStatus)
final backendStatusProvider = BackendStatusProvider._();

/// Result of the `ping` healthcheck. Watched by the home screen.

final class BackendStatusProvider
    extends $FunctionalProvider<AsyncValue<void>, void, FutureOr<void>>
    with $FutureModifier<void>, $FutureProvider<void> {
  /// Result of the `ping` healthcheck. Watched by the home screen.
  BackendStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backendStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backendStatusHash();

  @$internal
  @override
  $FutureProviderElement<void> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<void> create(Ref ref) {
    return backendStatus(ref);
  }
}

String _$backendStatusHash() => r'0a59facc8937010bb18fba80f1ce15d4c6b65990';
