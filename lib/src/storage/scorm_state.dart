import '../cmi/cmi_data_model.dart';
import '../progress/scorm_events.dart';

/// A friendly, version-agnostic view of resumable learner state.
///
/// Use this to convert progress coming from your own API into the raw CMI map
/// the SDK expects (and vice-versa), without memorizing SCORM element names.
///
/// ```dart
/// final state = ScormState(
///   lessonLocation: 'page-7',
///   suspendData: '<engine blob>',
///   lessonStatus: ScormLessonStatus.incomplete,
///   scoreRaw: 42,
/// );
/// storageProvider returns state.toScorm12Map();
/// ```
class ScormState {
  /// Creates a resumable state. All fields are optional; only non-null values
  /// are written into the CMI map (the rest keep their defaults).
  const ScormState({
    this.lessonLocation,
    this.suspendData,
    this.lessonStatus,
    this.scoreRaw,
    this.scoreMin,
    this.scoreMax,
    this.totalTime,
  });

  /// Bookmark / last visited location (`cmi.core.lesson_location`).
  final String? lessonLocation;

  /// Opaque resume blob the course author stores (`cmi.suspend_data`).
  final String? suspendData;

  /// Completion / pass status (`cmi.core.lesson_status`).
  final ScormLessonStatus? lessonStatus;

  /// Raw score (`cmi.core.score.raw`).
  final double? scoreRaw;

  /// Minimum score (`cmi.core.score.min`).
  final double? scoreMin;

  /// Maximum score (`cmi.core.score.max`).
  final double? scoreMax;

  /// Accumulated time across previous sessions (`cmi.core.total_time`).
  final Duration? totalTime;

  /// Whether this state carries anything worth resuming.
  bool get isEmpty =>
      (lessonLocation == null || lessonLocation!.isEmpty) &&
      (suspendData == null || suspendData!.isEmpty) &&
      lessonStatus == null &&
      scoreRaw == null;

  /// Serializes to the SCORM 1.2 CMI map consumed by [ScormStorageProvider].
  Map<String, String> toScorm12Map() {
    final map = <String, String>{};
    if (lessonLocation != null) {
      map['cmi.core.lesson_location'] = lessonLocation!;
    }
    if (suspendData != null) map['cmi.suspend_data'] = suspendData!;
    if (lessonStatus != null) {
      map['cmi.core.lesson_status'] = lessonStatus!.scormValue;
    }
    if (scoreRaw != null) map['cmi.core.score.raw'] = _num(scoreRaw!);
    if (scoreMin != null) map['cmi.core.score.min'] = _num(scoreMin!);
    if (scoreMax != null) map['cmi.core.score.max'] = _num(scoreMax!);
    if (totalTime != null) {
      map['cmi.core.total_time'] = ScormTime.formatTimespan(totalTime!);
    }
    return map;
  }

  /// Rebuilds a [ScormState] from a SCORM 1.2 CMI map (e.g. what your API
  /// stored). Unknown / missing keys are ignored.
  factory ScormState.fromScorm12Map(Map<String, String> map) {
    double? toDouble(String? v) =>
        (v == null || v.isEmpty) ? null : double.tryParse(v);
    final status = map['cmi.core.lesson_status'];
    final total = map['cmi.core.total_time'];
    return ScormState(
      lessonLocation: map['cmi.core.lesson_location'],
      suspendData: map['cmi.suspend_data'],
      lessonStatus: status == null ? null : ScormLessonStatus.parse(status),
      scoreRaw: toDouble(map['cmi.core.score.raw']),
      scoreMin: toDouble(map['cmi.core.score.min']),
      scoreMax: toDouble(map['cmi.core.score.max']),
      totalTime: total == null ? null : ScormTime.parseTimespan(total),
    );
  }

  static String _num(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}
