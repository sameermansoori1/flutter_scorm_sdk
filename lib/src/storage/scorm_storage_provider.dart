/// Module 6 - Storage Provider (abstract interface).
///
/// Persists the serialized CMI state for a single course attempt. Implement
/// this to back state with SharedPreferences, Hive, SQLite, a REST API,
/// Firebase, or any custom store.
abstract class ScormStorageProvider {
  /// Loads the previously saved CMI state, or `null` if there is none.
  Future<Map<String, String>?> load();

  /// Persists the serialized CMI [state].
  Future<void> save(Map<String, String> state);

  /// Clears any saved state (e.g. to start a fresh attempt).
  Future<void> clear();
}
