/// Analytics events emitted by the SDK.
enum ScormAnalyticsEvent {
  /// The course was launched.
  courseStarted,

  /// The course reached a completed/passed/failed state.
  courseCompleted,

  /// A page / SCO was visited (bookmark changed).
  pageVisited,

  /// The score changed.
  scoreChanged,

  /// The bookmark / lesson location changed.
  bookmarkChanged,
}

/// Module 9 - Analytics Engine (interface).
///
/// Implement this to forward learner events to your analytics backend. A no-op
/// default is used when none is supplied.
///
/// Full event emission and an xAPI/LRS bridge land in v2.0/v3.0; the interface
/// is defined now so it can be wired without an API change.
abstract class ScormAnalyticsProvider {
  /// Called when [event] occurs, with optional [data].
  void track(ScormAnalyticsEvent event, {Map<String, Object?> data});
}

/// Default analytics provider that ignores all events.
class NoopAnalyticsProvider implements ScormAnalyticsProvider {
  /// Creates a no-op analytics provider.
  const NoopAnalyticsProvider();

  @override
  void track(ScormAnalyticsEvent event, {Map<String, Object?> data = const {}}) {}
}
