/// Lesson status as reported by SCORM 1.2 `cmi.core.lesson_status`.
enum ScormLessonStatus {
  /// Learner has not started (or status is unknown).
  notAttempted,

  /// Learner has started but not finished.
  incomplete,

  /// Learner browsed the content.
  browsed,

  /// Learner finished the content.
  completed,

  /// Learner met the mastery score / passing requirement.
  passed,

  /// Learner did not meet the passing requirement.
  failed;

  /// Parses a raw SCORM 1.2 status string into a [ScormLessonStatus].
  static ScormLessonStatus parse(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'incomplete':
        return ScormLessonStatus.incomplete;
      case 'browsed':
        return ScormLessonStatus.browsed;
      case 'completed':
        return ScormLessonStatus.completed;
      case 'passed':
        return ScormLessonStatus.passed;
      case 'failed':
        return ScormLessonStatus.failed;
      case 'not attempted':
      default:
        return ScormLessonStatus.notAttempted;
    }
  }

  /// Whether this status counts as course completion.
  bool get isComplete =>
      this == ScormLessonStatus.completed ||
      this == ScormLessonStatus.passed ||
      this == ScormLessonStatus.failed;

  /// The raw SCORM 1.2 string for this status (e.g. `not attempted`).
  String get scormValue {
    switch (this) {
      case ScormLessonStatus.notAttempted:
        return 'not attempted';
      case ScormLessonStatus.incomplete:
        return 'incomplete';
      case ScormLessonStatus.browsed:
        return 'browsed';
      case ScormLessonStatus.completed:
        return 'completed';
      case ScormLessonStatus.passed:
        return 'passed';
      case ScormLessonStatus.failed:
        return 'failed';
    }
  }
}

/// A snapshot of learner progress, emitted on every meaningful state change.
class ScormProgress {
  /// Creates a progress snapshot.
  const ScormProgress({
    required this.status,
    required this.lessonLocation,
    required this.scoreRaw,
    required this.scoreMin,
    required this.scoreMax,
    required this.sessionTime,
    required this.totalTime,
    required this.completed,
  });

  /// Current lesson status.
  final ScormLessonStatus status;

  /// Current bookmark / lesson location.
  final String lessonLocation;

  /// Raw score, if reported.
  final double? scoreRaw;

  /// Minimum possible score, if reported.
  final double? scoreMin;

  /// Maximum possible score, if reported.
  final double? scoreMax;

  /// Accumulated time for the current session.
  final Duration sessionTime;

  /// Total accumulated time across sessions.
  final Duration totalTime;

  /// Whether the course is considered complete.
  final bool completed;

  /// Score normalized to a 0..1 range using min/max when available.
  double? get normalizedScore {
    if (scoreRaw == null) return null;
    final min = scoreMin ?? 0;
    final max = scoreMax ?? 100;
    if (max <= min) return null;
    return ((scoreRaw! - min) / (max - min)).clamp(0.0, 1.0);
  }

  @override
  String toString() =>
      'ScormProgress(status: ${status.name}, location: $lessonLocation, '
      'score: $scoreRaw, completed: $completed)';
}

/// The final result delivered when a course completes / terminates.
class ScormResult {
  /// Creates a course result.
  const ScormResult({
    required this.status,
    required this.scoreRaw,
    required this.passed,
    required this.totalTime,
  });

  /// Final lesson status.
  final ScormLessonStatus status;

  /// Final raw score, if reported.
  final double? scoreRaw;

  /// Whether the learner passed.
  final bool passed;

  /// Total accumulated time across sessions.
  final Duration totalTime;

  @override
  String toString() =>
      'ScormResult(status: ${status.name}, score: $scoreRaw, passed: $passed)';
}

/// Callback signatures used by the public API.
typedef ScormProgressCallback = void Function(ScormProgress progress);

/// Invoked once the course is considered complete.
typedef ScormCompletedCallback = void Function(ScormResult result);

/// Invoked when the score changes.
typedef ScormScoreCallback = void Function(double? scoreRaw);

/// Invoked when the bookmark / lesson location changes.
typedef ScormBookmarkCallback = void Function(String location);
