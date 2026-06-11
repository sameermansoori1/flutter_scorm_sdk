import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'scorm_storage_provider.dart';

/// Default [ScormStorageProvider] backed by `SharedPreferences`.
///
/// State is keyed by [courseId] so multiple courses can be tracked
/// independently on the same device.
class SharedPrefsStorageProvider implements ScormStorageProvider {
  /// Creates a provider that stores state for the given [courseId].
  SharedPrefsStorageProvider({required this.courseId});

  /// Unique identifier for the course attempt (typically the manifest id).
  final String courseId;

  String get _key => 'flutter_scorm_sdk.state.$courseId';

  @override
  Future<Map<String, String>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v?.toString() ?? ''));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(Map<String, String> state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(state));
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
