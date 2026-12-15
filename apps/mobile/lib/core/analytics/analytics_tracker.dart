/// Product-analytics sink.
///
/// MVP 7 ships a no-op implementation; a concrete provider (PostHog,
/// Firebase Analytics, ...) can be dropped in behind this interface
/// without touching call sites. Event names are stable strings.
abstract interface class AnalyticsTracker {
  void recordEvent(String name, [Map<String, Object?> properties = const {}]);
}

/// Default tracker that drops every event (no third-party collection).
class NoopAnalyticsTracker implements AnalyticsTracker {
  const new();

  @override
  void recordEvent(String name, [Map<String, Object?> properties = const {}]) {}
}
