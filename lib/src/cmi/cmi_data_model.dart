import '../runtime/scorm_version.dart';

/// Module 5 - CMI State Engine (abstract contract).
///
/// Stores runtime values, validates reads/writes, tracks modifications and
/// serializes state for persistence and for seeding the in-WebView shadow copy.
abstract class CmiDataModel {
  /// The SCORM version this model implements.
  ScormVersion get version;

  /// The last error code set by [getValue] / [setValue].
  int get lastError;

  /// Resets [lastError] to "no error".
  void clearError();

  /// Reads [element]. On failure returns an empty string and sets [lastError].
  String getValue(String element);

  /// Writes [value] to [element]. Returns `true` on success, otherwise sets
  /// [lastError] and returns `false`.
  bool setValue(String element, String value);

  /// Whether any value changed since the last [markClean].
  bool get isDirty;

  /// Marks the model as persisted (clears the dirty flag).
  void markClean();

  /// Serializes the persisted state to a JSON-compatible map.
  Map<String, String> toJson();

  /// Restores state from a previously serialized map (used on resume).
  void loadFrom(Map<String, String> data);

  /// The full element map used to seed the JavaScript shadow copy so that
  /// `GetValue` can answer synchronously inside the WebView.
  Map<String, String> exportForJs();
}

/// Helpers for the SCORM `CMITimespan` format `HHHH:MM:SS.SS`.
class ScormTime {
  const ScormTime._();

  /// Parses a SCORM 1.2 timespan into a [Duration]. Returns [Duration.zero]
  /// for malformed input.
  static Duration parseTimespan(String? value) {
    if (value == null || value.trim().isEmpty) return Duration.zero;
    final parts = value.trim().split(':');
    if (parts.length != 3) return Duration.zero;
    final hours = int.tryParse(parts[0]) ?? 0;
    final minutes = int.tryParse(parts[1]) ?? 0;
    final secondsParts = parts[2].split('.');
    final seconds = int.tryParse(secondsParts[0]) ?? 0;
    final centis =
        secondsParts.length > 1 ? int.tryParse(secondsParts[1].padRight(2, '0').substring(0, 2)) ?? 0 : 0;
    return Duration(
      hours: hours,
      minutes: minutes,
      seconds: seconds,
      milliseconds: centis * 10,
    );
  }

  /// Formats a [Duration] as a SCORM 1.2 timespan `HHHH:MM:SS.SS`.
  static String formatTimespan(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final centis = (duration.inMilliseconds % 1000) ~/ 10;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(hours)}:${two(minutes)}:${two(seconds)}.${two(centis)}';
  }
}
