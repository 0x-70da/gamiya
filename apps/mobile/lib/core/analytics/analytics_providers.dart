import 'package:gamiya/core/analytics/analytics_tracker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'analytics_providers.g.dart';

/// Provides the analytics tracker (no-op until a provider is configured).
@Riverpod(keepAlive: true)
AnalyticsTracker analyticsTracker(Ref ref) => const NoopAnalyticsTracker();
