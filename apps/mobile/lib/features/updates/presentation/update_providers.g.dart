// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Checks the public release manifest for a newer build (null when current
/// or when the check cannot complete).

@ProviderFor(appUpdate)
final appUpdateProvider = AppUpdateProvider._();

/// Checks the public release manifest for a newer build (null when current
/// or when the check cannot complete).

final class AppUpdateProvider
    extends
        $FunctionalProvider<
          AsyncValue<AppUpdateInfo?>,
          AppUpdateInfo?,
          FutureOr<AppUpdateInfo?>
        >
    with $FutureModifier<AppUpdateInfo?>, $FutureProvider<AppUpdateInfo?> {
  /// Checks the public release manifest for a newer build (null when current
  /// or when the check cannot complete).
  AppUpdateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appUpdateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appUpdateHash();

  @$internal
  @override
  $FutureProviderElement<AppUpdateInfo?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AppUpdateInfo?> create(Ref ref) {
    return appUpdate(ref);
  }
}

String _$appUpdateHash() => r'ac529e691208c5f58c52ecd958d963d5803fdbaf';
