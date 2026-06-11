import '../runtime/scorm_version.dart';

/// Describes a parsed SCORM package, produced by the package loader.
class CourseManifest {
  /// Creates a course manifest.
  const CourseManifest({
    required this.version,
    required this.launchUrl,
    required this.title,
    required this.identifier,
    required this.contentRoot,
  });

  /// Detected SCORM version.
  final ScormVersion version;

  /// Relative path (within [contentRoot]) of the launch file, e.g.
  /// `index.html` or `story.html`.
  final String launchUrl;

  /// Human readable course title from the manifest.
  final String title;

  /// Stable package identifier from the manifest (used as a storage key).
  final String identifier;

  /// Absolute path to the extracted package root (the folder that contains
  /// `imsmanifest.xml`).
  final String contentRoot;

  @override
  String toString() =>
      'CourseManifest(version: ${version.label}, title: $title, '
      'identifier: $identifier, launchUrl: $launchUrl)';
}
