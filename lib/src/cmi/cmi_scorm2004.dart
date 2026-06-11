import '../runtime/scorm_error.dart';
import '../runtime/scorm_version.dart';
import 'cmi_data_model.dart';

/// SCORM 2004 implementation of [CmiDataModel].
///
/// Stub for v1.5. The element set, sequencing and `success_status` /
/// `completion_status` separation will be implemented in a later release. The
/// class exists now so the runtime bridge can branch on version without a
/// later refactor.
class CmiScorm2004 extends CmiDataModel {
  final Map<String, String> _values = {
    'cmi.location': '',
    'cmi.completion_status': 'unknown',
    'cmi.success_status': 'unknown',
    'cmi.score.raw': '',
    'cmi.score.min': '',
    'cmi.score.max': '',
    'cmi.score.scaled': '',
    'cmi.suspend_data': '',
    'cmi.session_time': 'PT0H0M0S',
    'cmi.total_time': 'PT0H0M0S',
    'cmi.entry': 'ab-initio',
    'cmi.mode': 'normal',
    'cmi.credit': 'credit',
    'cmi.exit': '',
  };
  int _lastError = ScormError.noError;
  bool _dirty = false;

  @override
  ScormVersion get version => ScormVersion.scorm2004;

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
    return _values[element] ?? '';
  }

  @override
  bool setValue(String element, String value) {
    clearError();
    _values[element] = value;
    _dirty = true;
    return true;
  }

  @override
  Map<String, String> toJson() => Map<String, String>.from(_values);

  @override
  void loadFrom(Map<String, String> data) {
    _values.addAll(data);
    _dirty = false;
  }

  @override
  Map<String, String> exportForJs() => Map<String, String>.from(_values);
}
