import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_static/shelf_static.dart';

import '../runtime/scorm_error.dart';

/// Module 2 - Local HTTP Server.
///
/// Serves the extracted SCORM content from a local directory so the WebView can
/// load it over `http://` (avoiding `file://` XHR/fetch limitations that break
/// Storyline / Captivate packages). Uses a dynamically allocated port.
class LocalContentServer {
  HttpServer? _server;

  /// Whether the server is currently running.
  bool get isRunning => _server != null;

  /// The port the server is bound to, or `null` when stopped.
  int? get port => _server?.port;

  /// The base URL the content is served from, or `null` when stopped.
  String? get baseUrl => isRunning ? 'http://127.0.0.1:${_server!.port}' : null;

  /// Starts serving [rootDirectory] on `127.0.0.1` with a dynamic port.
  ///
  /// Returns the base URL. Safe to call when already running (no-op restart).
  Future<String> start(String rootDirectory) async {
    if (isRunning) return baseUrl!;

    final dir = Directory(rootDirectory);
    if (!await dir.exists()) {
      throw ScormException('Content root does not exist: $rootDirectory');
    }

    final handler = const Pipeline()
        .addMiddleware(_corsMiddleware())
        .addHandler(
          createStaticHandler(
            rootDirectory,
            defaultDocument: 'index.html',
            listDirectories: false,
          ),
        );

    try {
      // Port 0 lets the OS allocate a free port.
      _server = await shelf_io.serve(handler, InternetAddress.loopbackIPv4, 0);
      _server!.autoCompress = true;
    } catch (e) {
      throw ScormException('Failed to start local content server', cause: e);
    }
    return baseUrl!;
  }

  /// Stops the server if running.
  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  Middleware _corsMiddleware() {
    return (Handler inner) {
      return (Request request) async {
        if (request.method == 'OPTIONS') {
          return Response.ok('', headers: _corsHeaders);
        }
        final response = await inner(request);
        return response.change(headers: _corsHeaders);
      };
    };
  }

  static const Map<String, String> _corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Origin, Content-Type, Accept',
  };
}
