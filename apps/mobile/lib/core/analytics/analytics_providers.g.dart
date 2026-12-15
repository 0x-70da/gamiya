// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analytics_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the analytics tracker (no-op until a provider is configured).

@ProviderFor(analyticsTracker)
final analyticsTrackerProvider = AnalyticsTrackerProvider._();

/// Provides the analytics tracker (no-op until a provider is configured).

final class AnalyticsTrackerProvider
    extends
        $FunctionalProvider<
          AnalyticsTracker,
          AnalyticsTracker,
          AnalyticsTracker
        >
    with $Provider<AnalyticsTracker> {
  /// Provides the analytics tracker (no-op until a provider is configured).
  AnalyticsTrackerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsTrackerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsTrackerHash();

  @$internal
  @override
  $ProviderElement<AnalyticsTracker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AnalyticsTracker create(Ref ref) {
    return analyticsTracker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnalyticsTracker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnalyticsTracker>(value),
    );
  }
}

String _$analyticsTrackerHash() => r'c78fa06f2611bce917e83c01b6d1658cf604bc77';
