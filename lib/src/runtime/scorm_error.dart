/// SCORM 1.2 runtime error codes and their canonical strings.
///
/// These mirror the codes a browser-based LMS returns from
/// `LMSGetLastError()` / `LMSGetErrorString()` so content behaves identically.
class ScormError {
  const ScormError._();

  /// No error.
  static const int noError = 0;

  /// General exception.
  static const int generalException = 101;

  /// Invalid argument error.
  static const int invalidArgument = 201;

  /// Element cannot have children.
  static const int elementCannotHaveChildren = 202;

  /// Element not an array - cannot have count.
  static const int elementNotArray = 203;

  /// Not initialized.
  static const int notInitialized = 301;

  /// Not implemented error.
  static const int notImplemented = 401;

  /// Invalid set value, element is a keyword.
  static const int invalidSetKeyword = 402;

  /// Element is read only.
  static const int elementReadOnly = 403;

  /// Element is write only.
  static const int elementWriteOnly = 404;

  /// Incorrect data type.
  static const int incorrectDataType = 405;

  /// Canonical error string for a SCORM 1.2 error [code].
  static String stringFor(int code) {
    switch (code) {
      case noError:
        return 'No error';
      case generalException:
        return 'General exception';
      case invalidArgument:
        return 'Invalid argument error';
      case elementCannotHaveChildren:
        return 'Element cannot have children';
      case elementNotArray:
        return 'Element not an array - cannot have count';
      case notInitialized:
        return 'Not initialized';
      case notImplemented:
        return 'Not implemented error';
      case invalidSetKeyword:
        return 'Invalid set value, element is a keyword';
      case elementReadOnly:
        return 'Element is read only';
      case elementWriteOnly:
        return 'Element is write only';
      case incorrectDataType:
        return 'Incorrect data type';
      default:
        return 'Unknown error';
    }
  }
}

/// An error surfaced to the host application via [ScormPlayer.onError].
class ScormException implements Exception {
  /// Creates a SCORM exception with a human readable [message].
  const ScormException(this.message, {this.cause});

  /// Description of what went wrong.
  final String message;

  /// The underlying error, if any.
  final Object? cause;

  @override
  String toString() =>
      'ScormException: $message${cause != null ? ' ($cause)' : ''}';
}
