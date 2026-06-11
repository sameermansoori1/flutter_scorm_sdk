/// The most complete Flutter SCORM runtime SDK.
///
/// Load, play, track, resume and report SCORM 1.2 content (SCORM 2004 scaffolded
/// for v1.5) inside an in-app WebView, exactly like a browser-based LMS.
library;

// Public player widget.
export 'src/player/scorm_player.dart';

// Models.
export 'src/loader/course_manifest.dart';
export 'src/runtime/scorm_version.dart';
export 'src/runtime/scorm_error.dart';
export 'src/progress/scorm_events.dart';

// Storage providers (implement ScormStorageProvider for custom backends).
export 'src/storage/scorm_storage_provider.dart';
export 'src/storage/shared_prefs_storage_provider.dart';
export 'src/storage/in_memory_storage_provider.dart';
export 'src/storage/scorm_state.dart';

// Analytics.
export 'src/analytics/analytics_provider.dart';

// Debug console.
export 'src/debug/debug_console.dart' show ScormDebugController, ScormDebugConsole, ScormLogEntry;

// Lower-level building blocks (advanced use / custom players).
export 'src/loader/package_loader.dart';
export 'src/loader/manifest_parser.dart';
export 'src/server/local_content_server.dart';
export 'src/cmi/cmi_data_model.dart' show CmiDataModel, ScormTime;
export 'src/cmi/cmi_scorm12.dart';
export 'src/cmi/cmi_scorm2004.dart';
export 'src/resume/resume_engine.dart';
export 'src/progress/progress_engine.dart';
