import '../runtime/scorm_error.dart';
import '../runtime/scorm_version.dart';
import 'cmi_data_model.dart';

/// SCORM 1.2 implementation of [CmiDataModel].
class CmiScorm12 extends CmiDataModel {
  CmiScorm12() {
    _values.addAll(_defaults);
  }

  final Map<String, String> _values = {};
  int _lastError = ScormError.noError;
  bool _dirty = false;

  /// Read-only elements: writing them yields error 403.
  static const Set<String> _readOnly = {
    'cmi.core.student_id',
    'cmi.core.student_name',
    'cmi.core.credit',
    'cmi.core.entry',
    'cmi.core.total_time',
    'cmi.core.lesson_mode',
    'cmi.launch_data',
    'cmi.comments_from_lms',
    'cmi.student_data.mastery_score',
    'cmi.student_data.max_time_allowed',
    'cmi.student_data.time_limit_action',
  };

  /// Write-only elements: reading them yields error 404.
  static const Set<String> _writeOnly = {
    'cmi.core.exit',
    'cmi.core.session_time',
  };

  /// `_children` / `_count` keyword values that are always read-only.
  static const Map<String, String> _keywords = {
    'cmi.core._children':
        'student_id,student_name,lesson_location,credit,lesson_status,entry,score,total_time,lesson_mode,exit,session_time',
    'cmi.core.score._children': 'raw,min,max',
    'cmi.objectives._children': 'id,score,status',
    'cmi.objectives._count': '0',
    'cmi.interactions._children':
        'id,objectives,time,type,correct_responses,weighting,student_response,result,latency',
    'cmi.interactions._count': '0',
    'cmi.student_data._children': 'mastery_score,max_time_allowed,time_limit_action',
  };

  static const Map<String, String> _defaults = {
    'cmi.core.student_id': '',
    'cmi.core.student_name': '',
    'cmi.core.lesson_location': '',
    'cmi.core.credit': 'credit',
    'cmi.core.lesson_status': 'not attempted',
    'cmi.core.entry': 'ab-initio',
    'cmi.core.score.raw': '',
    'cmi.core.score.min': '',
    'cmi.core.score.max': '',
    'cmi.core.total_time': '00:00:00.00',
    'cmi.core.lesson_mode': 'normal',
    'cmi.core.exit': '',
    'cmi.core.session_time': '00:00:00.00',
    'cmi.suspend_data': '',
    'cmi.launch_data': '',
    'cmi.comments': '',
    'cmi.comments_from_lms': '',
  };

  static const Set<String> _validElements = {
    'cmi.core.student_id',
    'cmi.core.student_name',
    'cmi.core.lesson_location',
    'cmi.core.credit',
    'cmi.core.lesson_status',
    'cmi.core.entry',
    'cmi.core.score.raw',
    'cmi.core.score.min',
    'cmi.core.score.max',
    'cmi.core.total_time',
    'cmi.core.lesson_mode',
    'cmi.core.exit',
    'cmi.core.session_time',
    'cmi.suspend_data',
    'cmi.launch_data',
    'cmi.comments',
    'cmi.comments_from_lms',
  };

  static const Set<String> _validStatuses = {
    'passed',
    'completed',
    'failed',
    'incomplete',
    'browsed',
    'not attempted',
  };

  @override
  ScormVersion get version => ScormVersion.scorm12;

  @override
  int get lastError => _lastError;

  @override
  void clearError() => _lastError = ScormError.noError;

  @override
  bool get isDirty => _dirty;

  @override
  void markClean() => _dirty = false;

  @override
  String getValue(String element) {
    clearError();
    if (_keywords.containsKey(element)) return _keywords[element]!;
    if (_writeOnly.contains(element)) {
      _lastError = ScormError.elementWriteOnly;
      return '';
    }
    if (!_validElements.contains(element)) {
      _lastError = ScormError.notImplemented;
      return '';
    }
    return _values[element] ?? '';
  }

  @override
  bool setValue(String element, String value) {
    clearError();
    if (_keywords.containsKey(element)) {
      _lastError = ScormError.elementReadOnly;
      return false;
    }
    if (_readOnly.contains(element)) {
      _lastError = ScormError.elementReadOnly;
      return false;
    }
    if (!_validElements.contains(element)) {
      _lastError = ScormError.notImplemented;
      return false;
    }
    if (!_validateType(element, value)) {
      _lastError = ScormError.incorrectDataType;
      return false;
    }
    _values[element] = value;
    _dirty = true;
    return true;
  }

  bool _validateType(String element, String value) {
    switch (element) {
      case 'cmi.core.lesson_status':
        return _validStatuses.contains(value.trim().toLowerCase());
      case 'cmi.core.score.raw':
      case 'cmi.core.score.min':
      case 'cmi.core.score.max':
        if (value.isEmpty) return true;
        return double.tryParse(value) != null;
      case 'cmi.core.exit':
        return value.isEmpty ||
            const {'time-out', 'suspend', 'logout'}.contains(value);
      default:
        return true;
    }
  }

  /// Adds the just-finished session time to the accumulated total time.
  /// Called on `LMSFinish` / terminate.
  void commitSessionTimeToTotal() {
    final session = ScormTime.parseTimespan(_values['cmi.core.session_time']);
    final total = ScormTime.parseTimespan(_values['cmi.core.total_time']);
    _values['cmi.core.total_time'] = ScormTime.formatTimespan(total + session);
    _dirty = true;
  }

  @override
  Map<String, String> toJson() => Map<String, String>.from(_values);

  @override
  void loadFrom(Map<String, String> data) {
    _values
      ..clear()
      ..addAll(_defaults)
      ..addAll(data);
    // A resumed attempt reports entry as "resume" (empty when bookmarked).
    if ((_values['cmi.core.lesson_location'] ?? '').isNotEmpty ||
        (_values['cmi.suspend_data'] ?? '').isNotEmpty) {
      _values['cmi.core.entry'] = 'resume';
    }
    // session_time always starts fresh for a new attempt.
    _values['cmi.core.session_time'] = '00:00:00.00';
    _dirty = false;
  }

  @override
  Map<String, String> exportForJs() {
    final out = <String, String>{}
      ..addAll(_values)
      ..addAll(_keywords);
    return out;
  }
}
