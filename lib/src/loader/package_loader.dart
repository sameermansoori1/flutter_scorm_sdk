import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../runtime/scorm_error.dart';
import 'course_manifest.dart';
import 'manifest_parser.dart';

/// Module 1 - Package Loader.
///
/// Downloads / opens a SCORM package, extracts it to a cache directory, detects
/// the launch file and SCORM version, and returns a [CourseManifest].
class PackageLoader {
  /// Creates a package loader.
  ///
  /// [useCache] reuses a previously extracted package when the same source is
  /// loaded again (enables fast resume / offline use).
  PackageLoader({this.useCache = true, ManifestParser? parser})
      : _parser = parser ?? const ManifestParser();

  /// Whether to reuse already-extracted packages.
  final bool useCache;

  final ManifestParser _parser;

  /// Loads a package from a remote [url] (a `.zip`).
  Future<CourseManifest> loadFromUrl(String url) async {
    final cacheDir = await _cacheDirFor('url:$url');
    if (useCache && await _hasManifest(cacheDir)) {
      return _parseFrom(cacheDir);
    }
    final Uint8ListBytes bytes;
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw ScormException(
          'Failed to download package (HTTP ${response.statusCode})',
        );
      }
      bytes = response.bodyBytes;
    } catch (e) {
      if (e is ScormException) rethrow;
      throw ScormException('Failed to download package from $url', cause: e);
    }
    await _extractBytes(bytes, cacheDir);
    return _parseFrom(cacheDir);
  }

  /// Loads a package from a local `.zip` [file].
  Future<CourseManifest> loadFromZip(File file) async {
    if (!await file.exists()) {
      throw ScormException('Package file not found: ${file.path}');
    }
    final cacheDir = await _cacheDirFor('zip:${file.path}:${await file.length()}');
    if (useCache && await _hasManifest(cacheDir)) {
      return _parseFrom(cacheDir);
    }
    await _extractBytes(await file.readAsBytes(), cacheDir);
    return _parseFrom(cacheDir);
  }

  /// Loads a package from an already-extracted [directory].
  Future<CourseManifest> loadFromDirectory(Directory directory) async {
    if (!await directory.exists()) {
      throw ScormException('Package directory not found: ${directory.path}');
    }
    return _parseFrom(directory);
  }

  Future<void> _extractBytes(List<int> bytes, Directory target) async {
    if (await target.exists()) {
      await target.delete(recursive: true);
    }
    await target.create(recursive: true);

    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (e) {
      throw ScormException('Failed to read ZIP archive', cause: e);
    }

    for (final entry in archive) {
      final outPath = p.join(target.path, entry.name);
      // Guard against zip-slip path traversal.
      if (!p.isWithin(target.path, outPath) &&
          p.normalize(outPath) != p.normalize(target.path)) {
        continue;
      }
      if (entry.isFile) {
        final outFile = File(outPath);
        await outFile.parent.create(recursive: true);
        await outFile.writeAsBytes(entry.content as List<int>);
      } else {
        await Directory(outPath).create(recursive: true);
      }
    }
  }

  Future<CourseManifest> _parseFrom(Directory extractedRoot) async {
    final manifestFile = await _findManifest(extractedRoot);
    if (manifestFile == null) {
      throw ScormException(
        'imsmanifest.xml not found in package at ${extractedRoot.path}',
      );
    }
    final content = await manifestFile.readAsString();
    return _parser.parse(content, contentRoot: manifestFile.parent.path);
  }

  /// Finds `imsmanifest.xml`, allowing for packages nested one level deep.
  Future<File?> _findManifest(Directory root) async {
    final direct = File(p.join(root.path, 'imsmanifest.xml'));
    if (await direct.exists()) return direct;
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is File && p.basename(entity.path) == 'imsmanifest.xml') {
        return entity;
      }
    }
    return null;
  }

  Future<bool> _hasManifest(Directory dir) async =>
      await dir.exists() && (await _findManifest(dir)) != null;

  Future<Directory> _cacheDirFor(String source) async {
    final base = await getApplicationSupportDirectory();
    final key = sha1.convert(source.codeUnits).toString().substring(0, 16);
    return Directory(p.join(base.path, 'flutter_scorm_sdk', 'packages', key));
  }
}

/// Alias kept readable in signatures above.
typedef Uint8ListBytes = List<int>;
