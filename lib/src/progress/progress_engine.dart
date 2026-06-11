import '../cmi/cmi_data_model.dart';
import '../runtime/scorm_version.dart';
import 'scorm_events.dart';

/// Module 8 - Progress Engine.
///
/// Reads the [CmiDataModel] to compute completion, score and elapsed time, and
/// emits [ScormProgress] / completion / score / bookmark events.
class ProgressEngine {
  /// Creates a progress engine over [model].
  ProgressEngine({
    required this.model,
    this.onProgress,
    this.onCompleted,
    this.onScoreChanged,
    this.onBookmarkChanged,
  });

  /// The data model to read from.
  final CmiDataModel model;

  /// Emitted on every meaningful change.
  final ScormProgressCallback? onProgress;

  /// Emitted once when the course becomes complete.
  final ScormCompletedCallback? onCompleted;

  /// Emitted when the score changes.
  final ScormScoreCallback? onScoreChanged;

  /// Emitted when the bookmark / lesson location changes.
  final ScormBookmarkCallback? onBookmarkChanged;

  DateTime? _sessionStart;
  double? _lastScore;
  String _lastLocation = '';
  bool _completedEmitted = false;

  /// Marks the start of the current session for live session-time tracking.
  void startSession() => _sessionStart = DateTime.now();

  /// The elapsed wall-clock time for the current session.
  Duration get sessionTime => _sessionStart == null
      ? Duration.zero
      : DateTime.now().difference(_sessionStart!);

  bool get _is2004 => model.version == ScormVersion.scorm2004;

  String _statusKey() =>
      _is2004 ? 'cmi.completion_status' : 'cmi.core.lesson_status';
  String _locationKey() => _is2004 ? 'cmi.location' : 'cmi.core.lesson_location';
  String _scoreRawKey() => _is2004 ? 'cmi.score.raw' : 'cmi.core.score.raw';
  String _scoreMinKey() => _is2004 ? 'cmi.score.min' : 'cmi.core.score.min';
  String _scoreMaxKey() => _is2004 ? 'cmi.score.max' : 'cmi.core.score.max';
  String _totalTimeKey() => _is2004 ? 'cmi.total_time' : 'cmi.core.total_time';

  /// Builds a snapshot from the current model state.
  ScormProgress snapshot() {
    final status = ScormLessonStatus.parse(_read(_statusKey()));
    return ScormProgress(
      status: status,
      lessonLocation: _read(_locationKey()),
      scoreRaw: _readDouble(_scoreRawKey()),
      scoreMin: _readDouble(_scoreMinKey()),
      scoreMax: _readDouble(_scoreMaxKey()),
      sessionTime: sessionTime,
      totalTime: ScormTime.parseTimespan(_read(_totalTimeKey())),
      completed: status.isComplete,
    );
  }

  /// Re-evaluates state and fires any events whose underlying value changed.
  void evaluate() {
    final progress = snapshot();
    onProgress?.call(progress);

    if (progress.scoreRaw != _lastScore) {
      _lastScore = progress.scoreRaw;
      onScoreChanged?.call(progress.scoreRaw);
    }

    if (progress.lessonLocation != _lastLocation) {
      _lastLocation = progress.lessonLocation;
      onBookmarkChanged?.call(progress.lessonLocation);
    }

    if (progress.completed && !_completedEmitted) {
      _completedEmitted = true;
      onCompleted?.call(
        ScormResult(
          status: progress.status,
          scoreRaw: progress.scoreRaw,
          passed: progress.status == ScormLessonStatus.passed ||
              progress.status == ScormLessonStatus.completed,
          totalTime: progress.totalTime,
        ),
      );
    }
  }

  String _read(String key) {
    model.clearError();
    return model.getValue(key);
  }

  double? _readDouble(String key) {
    final raw = _read(key);
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }
}
