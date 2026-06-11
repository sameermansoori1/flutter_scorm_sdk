/// The SCORM specification a package targets.
enum ScormVersion {
  /// SCORM 1.2 (uses the `API` object and `LMS*` functions).
  scorm12,

  /// SCORM 2004 (uses the `API_1484_11` object and bare function names).
  scorm2004,

  /// Could not be determined from the manifest.
  unknown;

  /// Human readable label.
  String get label {
    switch (this) {
      case ScormVersion.scorm12:
        return 'SCORM 1.2';
      case ScormVersion.scorm2004:
        return 'SCORM 2004';
      case ScormVersion.unknown:
        return 'Unknown';
    }
  }

  /// The JavaScript global the content discovers for this version.
  /// SCORM 1.2 uses `API`; SCORM 2004 uses `API_1484_11`.
  String get apiGlobalName =>
      this == ScormVersion.scorm2004 ? 'API_1484_11' : 'API';
}
