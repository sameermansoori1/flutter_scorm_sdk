import '../cmi/cmi_data_model.dart';
import '../storage/scorm_storage_provider.dart';

/// Module 7 - Resume Engine.
///
/// Loads previously persisted state from a [ScormStorageProvider] and seeds the
/// [CmiDataModel] so the course resumes from the exact last position
/// (`suspend_data`, `lesson_location`, completion status and scores restored,
/// and `entry` flipped to `resume`).
class ResumeEngine {
  /// Creates a resume engine backed by [storage].
  const ResumeEngine(this.storage);

  /// The storage provider holding the saved state.
  final ScormStorageProvider storage;

  /// Restores saved state into [model]. Returns `true` if prior state existed.
  Future<bool> restore(CmiDataModel model) async {
    final saved = await storage.load();
    if (saved == null || saved.isEmpty) return false;
    model.loadFrom(saved);
    return true;
  }

  /// Persists the current [model] state.
  Future<void> persist(CmiDataModel model) async {
    await storage.save(model.toJson());
    model.markClean();
  }

  /// Clears saved state to start a fresh attempt.
  Future<void> reset() => storage.clear();
}
