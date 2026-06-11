import 'scorm_state.dart';
import 'scorm_storage_provider.dart';

/// A [ScormStorageProvider] that holds state in memory.
///
/// Handy for **injecting resume state** (e.g. progress fetched from your own
/// API) and for tests. Seed it with a raw CMI map or a [ScormState]:
///
/// ```dart
/// ScormPlayer(
///   packageUrl: url,
///   storageProvider: InMemoryStorageProvider.fromState(
///     const ScormState(lessonLocation: 'page-7', suspendData: '...'),
///   ),
/// );
/// ```
class InMemoryStorageProvider implements ScormStorageProvider {
  /// Creates a provider seeded with an optional raw CMI [initial] map.
  InMemoryStorageProvider([Map<String, String>? initial])
      : _state = initial == null ? null : Map<String, String>.from(initial);

  /// Creates a provider seeded from a friendly [ScormState].
  InMemoryStorageProvider.fromState(ScormState state)
      : _state = state.isEmpty ? null : state.toScorm12Map();

  Map<String, String>? _state;

  /// The most recently saved state as a [ScormState] (for inspection).
  ScormState? get currentState =>
      _state == null ? null : ScormState.fromScorm12Map(_state!);

  @override
  Future<Map<String, String>?> load() async =>
      _state == null ? null : Map<String, String>.from(_state!);

  @override
  Future<void> save(Map<String, String> state) async =>
      _state = Map<String, String>.from(state);

  @override
  Future<void> clear() async => _state = null;
}
