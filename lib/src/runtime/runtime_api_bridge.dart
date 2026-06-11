import '../cmi/cmi_data_model.dart';
import '../cmi/cmi_scorm12.dart';

/// A SCORM runtime lifecycle event the bridge surfaces to the player.
enum ScormRuntimeEvent { initialize, setValue, commit, finish }

/// Module 4 - Runtime API Bridge.
///
/// Receives the asynchronous calls forwarded from the injected JavaScript API,
/// applies them to the [CmiDataModel] (the Dart source of truth), and notifies
/// listeners so progress can be computed and state persisted.
class RuntimeApiBridge {
  /// Creates a bridge over [model].
  RuntimeApiBridge({
    required this.model,
    this.onInitialize,
    this.onSetValue,
    this.onCommit,
    this.onFinish,
    this.onLog,
  });

  /// The data model receiving the writes.
  final CmiDataModel model;

  /// Called when the content invokes `Initialize`.
  final void Function()? onInitialize;

  /// Called after a successful `SetValue` with the element and value.
  final void Function(String element, String value)? onSetValue;

  /// Called when the content invokes `Commit`.
  final void Function()? onCommit;

  /// Called when the content invokes `Finish` / `Terminate`.
  final void Function()? onFinish;

  /// Optional log sink (used by the debug console).
  final void Function(String line)? onLog;

  bool _initialized = false;
  bool _terminated = false;

  /// Whether `Initialize` has been called and `Finish` has not.
  bool get isInitialized => _initialized && !_terminated;

  /// Handles a forwarded JS call: [method] is version-agnostic
  /// (`Initialize` / `SetValue` / `Commit` / `Finish`).
  void handle(String method, Map<dynamic, dynamic> payload) {
    switch (method) {
      case 'Initialize':
        _initialized = true;
        _terminated = false;
        _log('Initialize()');
        onInitialize?.call();
        break;
      case 'SetValue':
        final element = payload['element']?.toString() ?? '';
        final value = payload['value']?.toString() ?? '';
        final ok = model.setValue(element, value);
        _log('SetValue("$element", "$value") => $ok');
        if (ok) onSetValue?.call(element, value);
        break;
      case 'Commit':
        _log('Commit()');
        onCommit?.call();
        break;
      case 'Finish':
        if (model is CmiScorm12) {
          (model as CmiScorm12).commitSessionTimeToTotal();
        }
        _terminated = true;
        _initialized = false;
        _log('Finish()');
        onFinish?.call();
        break;
      default:
        _log('Unknown method: $method');
    }
  }

  void _log(String line) => onLog?.call(line);
}
