import 'dart:collection';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../analytics/analytics_provider.dart';
import '../cmi/cmi_data_model.dart';
import '../cmi/cmi_scorm12.dart';
import '../cmi/cmi_scorm2004.dart';
import '../debug/debug_console.dart';
import '../loader/course_manifest.dart';
import '../loader/package_loader.dart';
import '../progress/progress_engine.dart';
import '../progress/scorm_events.dart';
import '../resume/resume_engine.dart';
import '../runtime/scorm_api_injection.dart';
import '../runtime/scorm_error.dart';
import '../runtime/scorm_version.dart';
import '../runtime/runtime_api_bridge.dart';
import '../server/local_content_server.dart';
import '../storage/scorm_storage_provider.dart';
import '../storage/shared_prefs_storage_provider.dart';

/// The public SCORM player widget.
///
/// Provide exactly one source: [packageUrl], [packageFile] or
/// [packageDirectory]. The widget loads and extracts the package, serves it
/// from a local HTTP server, renders it in an in-app WebView with the SCORM
/// runtime API injected, and tracks / resumes learner state.
class ScormPlayer extends StatefulWidget {
  /// Creates a SCORM player.
  const ScormPlayer({
    super.key,
    this.packageUrl,
    this.packageFile,
    this.packageDirectory,
    this.storageProvider,
    this.analyticsProvider,
    this.debugMode = false,
    this.onLoaded,
    this.onProgress,
    this.onCompleted,
    this.onError,
    this.loadingBuilder,
    this.errorBuilder,
  }) : assert(
          (packageUrl != null ? 1 : 0) +
                  (packageFile != null ? 1 : 0) +
                  (packageDirectory != null ? 1 : 0) ==
              1,
          'Provide exactly one of packageUrl, packageFile or packageDirectory.',
        );

  /// Remote `.zip` package URL.
  final String? packageUrl;

  /// Local `.zip` package file.
  final File? packageFile;

  /// Already-extracted package directory.
  final Directory? packageDirectory;

  /// State persistence. Defaults to [SharedPrefsStorageProvider] keyed by the
  /// manifest identifier.
  final ScormStorageProvider? storageProvider;

  /// Optional analytics sink.
  final ScormAnalyticsProvider? analyticsProvider;

  /// When true, shows a debug console toggle and logs runtime API calls.
  final bool debugMode;

  /// Called once the package is parsed and ready.
  final void Function(CourseManifest manifest)? onLoaded;

  /// Called on every meaningful progress change.
  final ScormProgressCallback? onProgress;

  /// Called once when the course completes.
  final ScormCompletedCallback? onCompleted;

  /// Called when loading or runtime errors occur.
  final void Function(ScormException error)? onError;

  /// Custom loading UI.
  final WidgetBuilder? loadingBuilder;

  /// Custom error UI.
  final Widget Function(BuildContext context, ScormException error)?
      errorBuilder;

  @override
  State<ScormPlayer> createState() => _ScormPlayerState();
}

class _ScormPlayerState extends State<ScormPlayer> with WidgetsBindingObserver {
  final LocalContentServer _server = LocalContentServer();
  late final ScormAnalyticsProvider _analytics =
      widget.analyticsProvider ?? const NoopAnalyticsProvider();
  final ScormDebugController _debug = ScormDebugController();

  CmiDataModel? _model;
  RuntimeApiBridge? _bridge;
  ResumeEngine? _resume;
  String? _launchUrl;
  ScormException? _error;
  bool _showConsole = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _persist();
    _server.stop();
    _debug.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _persist();
    }
  }

  Future<void> _bootstrap() async {
    try {
      final loader = PackageLoader();
      final CourseManifest manifest;
      if (widget.packageUrl != null) {
        manifest = await loader.loadFromUrl(widget.packageUrl!);
      } else if (widget.packageFile != null) {
        manifest = await loader.loadFromZip(widget.packageFile!);
      } else {
        manifest = await loader.loadFromDirectory(widget.packageDirectory!);
      }

      final model = manifest.version == ScormVersion.scorm2004
          ? CmiScorm2004()
          : CmiScorm12();

      final storage = widget.storageProvider ??
          SharedPrefsStorageProvider(courseId: manifest.identifier);
      final resume = ResumeEngine(storage);
      await resume.restore(model);

      final progress = ProgressEngine(
        model: model,
        onProgress: widget.onProgress,
        onScoreChanged: (score) =>
            _analytics.track(ScormAnalyticsEvent.scoreChanged, data: {
          'score': score,
        }),
        onBookmarkChanged: (loc) {
          _analytics.track(ScormAnalyticsEvent.bookmarkChanged,
              data: {'location': loc});
          _analytics.track(ScormAnalyticsEvent.pageVisited,
              data: {'location': loc});
        },
        onCompleted: (result) {
          _analytics.track(ScormAnalyticsEvent.courseCompleted, data: {
            'status': result.status.name,
            'score': result.scoreRaw,
          });
          widget.onCompleted?.call(result);
        },
      );

      final bridge = RuntimeApiBridge(
        model: model,
        onInitialize: () {
          progress.startSession();
          _analytics.track(ScormAnalyticsEvent.courseStarted);
          progress.evaluate();
        },
        onSetValue: (_, __) => progress.evaluate(),
        onCommit: () {
          progress.evaluate();
          _persist();
        },
        onFinish: () {
          progress.evaluate();
          _persist();
        },
        onLog: widget.debugMode ? _debug.log : null,
      );

      final baseUrl = await _server.start(manifest.contentRoot);

      setState(() {
        _model = model;
        _resume = resume;
        _bridge = bridge;
        _launchUrl = '$baseUrl/${manifest.launchUrl}';
      });
      widget.onLoaded?.call(manifest);
    } on ScormException catch (e) {
      _fail(e);
    } catch (e) {
      _fail(ScormException('Failed to load SCORM package', cause: e));
    }
  }

  void _fail(ScormException e) {
    if (!mounted) return;
    setState(() => _error = e);
    widget.onError?.call(e);
  }

  Future<void> _persist() async {
    final model = _model;
    final resume = _resume;
    if (model != null && resume != null && model.isDirty) {
      await resume.persist(model);
    }
  }

  void _onWebViewCreated(InAppWebViewController controller) {
    controller.addJavaScriptHandler(
      handlerName: kScormJsHandler,
      callback: (args) {
        if (args.isEmpty) return;
        final method = args[0]?.toString() ?? '';
        final payload = args.length > 1 && args[1] is Map
            ? args[1] as Map
            : const {};
        _bridge?.handle(method, payload);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return widget.errorBuilder?.call(context, _error!) ??
          _DefaultError(error: _error!);
    }
    if (_launchUrl == null || _model == null) {
      return widget.loadingBuilder?.call(context) ?? const _DefaultLoading();
    }

    final injection = buildScormApiJs(
      seed: _model!.exportForJs(),
      version: _model!.version,
      debug: widget.debugMode,
    );

    final webView = InAppWebView(
      initialUrlRequest: URLRequest(url: WebUri(_launchUrl!)),
      initialUserScripts: UnmodifiableListView<UserScript>([
        UserScript(
          source: injection,
          injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
          forMainFrameOnly: false,
        ),
      ]),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        mediaPlaybackRequiresUserGesture: false,
        transparentBackground: false,
        supportZoom: false,
        useShouldOverrideUrlLoading: false,
        allowFileAccessFromFileURLs: true,
        allowUniversalAccessFromFileURLs: true,
        clearCache: false,
      ),
      onWebViewCreated: _onWebViewCreated,
      onConsoleMessage: (controller, message) {
        if (widget.debugMode) _debug.log('console: ${message.message}');
      },
      onReceivedError: (controller, request, error) {
        if (request.isForMainFrame ?? false) {
          _fail(ScormException('WebView error: ${error.description}'));
        }
      },
    );

    return Stack(
      children: [
        Positioned.fill(child: webView),
        if (widget.debugMode)
          Positioned(
            right: 8,
            bottom: 8,
            child: FloatingActionButton.small(
              heroTag: 'scorm_debug_toggle',
              onPressed: () => setState(() => _showConsole = !_showConsole),
              child: Icon(_showConsole ? Icons.close : Icons.bug_report),
            ),
          ),
        if (widget.debugMode && _showConsole)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: MediaQuery.of(context).size.height * 0.4,
            child: ScormDebugConsole(controller: _debug),
          ),
      ],
    );
  }
}

class _DefaultLoading extends StatelessWidget {
  const _DefaultLoading();

  @override
  Widget build(BuildContext context) => const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading course...'),
          ],
        ),
      );
}

class _DefaultError extends StatelessWidget {
  const _DefaultError({required this.error});

  final ScormException error;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                error.message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      );
}
