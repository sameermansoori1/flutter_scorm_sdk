import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_scorm_sdk/flutter_scorm_sdk.dart';

/// A sample `scormState` exactly as returned by the backend API (the value of
/// the "scormState" field, decoded once from the response wrapper). It mixes
/// SCORM 1.2 (`cmi.core.*`) and 2004 (`cmi.*`) keys; we filter to 1.2 below.
const _sampleScormState =
    r'''{"cmi.core.lesson_status":"incomplete","cmi.core.exit":"suspend","cmi.completion_status":"incomplete","cmi.exit":"suspend","cmi.core.session_time":"0000:01:00.0","cmi.session_time":"0000:00:20.0","cmi.suspend_data":"{\"v\":2,\"d\":[123,34,112,114,111,103,114,101,115,115,34,58,256,108,263,115,111,110,265,267,34,48,266,256,112,266,54,52,44,34,105,278,276,287,99,266,49,284,286,275,277,275,290,58,49,125,301,284,49,289,291,293,287,296,256,298,300,302,34,50,305,299,307,295,316,312,125,284,51,320,318,256,309,34,311,322,34,304,297,291,331,315,334,299,331,324,338,300,284,52,320,301,331,345,342,326,288,342,347,284,53,325,285,308,346,313,54,357,294,327,346,303,366,314,368,341,310,335,344,368,356,353,313,55,287,364,313,56,380,278,313,57,384,267,313,49,328,381,347,347],\"cpv\":\"06eaHLrh\"}","cmi.core.entry":"resume","cmi.entry":"resume"}''';

/// Decodes the sample state and keeps only the SCORM 1.2 keys the runtime
/// needs (dropping the 2004 duplicates and write-only fields).
Map<String, String> sampleResumeSeed() {
  final stored = (jsonDecode(_sampleScormState) as Map<String, dynamic>)
      .map((k, v) => MapEntry(k, v?.toString() ?? ''));
  const writeOnly = {'cmi.core.exit', 'cmi.core.session_time'};
  final seed = <String, String>{};
  stored.forEach((key, value) {
    final is12 = key.startsWith('cmi.core.') || key == 'cmi.suspend_data';
    if (is12 && !writeOnly.contains(key)) seed[key] = value;
  });
  return seed;
}

void main() => runApp(const ScormExampleApp());

class ScormExampleApp extends StatelessWidget {
  const ScormExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter SCORM SDK Example',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // A small, public SCORM 1.2 sample (Rustici "golf examples"). Replace with
  // any SCORM 1.2 .zip URL, or pick a local file below.
  final _urlController = TextEditingController(
    text:
        'https://hekanize-dev.s3.eu-central-1.amazonaws.com/file-asset/b42c4c09-b2a9-4526-b2e4-b1a7855a5881.zip?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Date=20260611T103912Z&X-Amz-SignedHeaders=host&X-Amz-Credential=AKIAQMEY6GQ64KXR2ZGT%2F20260611%2Feu-central-1%2Fs3%2Faws4_request&X-Amz-Expires=900&X-Amz-Signature=9658778f3ecb31d38434dd6d502ee7790b3ce6f6e42e22447a4cbda2aafd7161',
  );

  // Resume values to inject. In a real app these come from your API; here you
  // can paste the cmi.core.lesson_location / cmi.suspend_data values you saw in
  // the debug console to verify the course reopens from that point.
  final _locationController = TextEditingController();
  final _suspendController = TextEditingController();

  void _openUrl() {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => PlayerPage(packageUrl: url)));
  }

  void _openWithInjectedProgress() {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    // Inject resume state. Swap InMemoryStorageProvider for your
    // ApiStorageProvider (see api_storage_provider.dart) to pull this from your
    // backend instead.
    final provider = InMemoryStorageProvider.fromState(
      ScormState(
        lessonLocation: _locationController.text.trim(),
        suspendData: _suspendController.text.trim(),
        lessonStatus: ScormLessonStatus.incomplete,
      ),
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerPage(packageUrl: url, storageProvider: provider),
      ),
    );
  }

  void _openWithSampleApiState() {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    // Inject the exact state returned by the backend API.
    final provider = InMemoryStorageProvider(sampleResumeSeed());

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerPage(packageUrl: url, storageProvider: provider),
      ),
    );
  }

  Future<void> _openFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    final path = result?.files.single.path;
    if (path == null || !mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PlayerPage(packageFile: File(path))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flutter SCORM SDK')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Load a SCORM 1.2 package'),
            const SizedBox(height: 12),
            TextField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'Package URL (.zip)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _openUrl,
              icon: const Icon(Icons.public),
              label: const Text('Open from URL'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _openFile,
              icon: const Icon(Icons.folder_open),
              label: const Text('Open local .zip'),
            ),
            const Divider(height: 32),
            const Text(
              'Inject resume progress (from your API)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'cmi.core.lesson_location',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _suspendController,
              minLines: 1,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'cmi.suspend_data',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: _openWithInjectedProgress,
              icon: const Icon(Icons.restore),
              label: const Text('Open & resume from injected progress'),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _openWithSampleApiState,
              icon: const Icon(Icons.cloud_download),
              label: const Text('Open & resume from sample API state'),
            ),
          ],
        ),
      ),
    );
  }
}

class PlayerPage extends StatefulWidget {
  const PlayerPage({
    super.key,
    this.packageUrl,
    this.packageFile,
    this.storageProvider,
  });

  final String? packageUrl;
  final File? packageFile;
  final ScormStorageProvider? storageProvider;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  ScormProgress? _progress;
  String _title = 'Course';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(28),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6, left: 12, right: 12),
            child: Text(
              _progress == null
                  ? 'Initializing...'
                  : 'Status: ${_progress!.status.name}  |  '
                        'Score: ${_progress!.scoreRaw ?? '-'}  |  '
                        'Bookmark: ${_progress!.lessonLocation.isEmpty ? '-' : _progress!.lessonLocation}',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
      ),
      body: ScormPlayer(
        packageUrl: widget.packageUrl,
        packageFile: widget.packageFile,
        storageProvider: widget.storageProvider,
        debugMode: true,
        onLoaded: (manifest) => setState(() => _title = manifest.title),
        onProgress: (p) => setState(() => _progress = p),
        onCompleted: (result) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Course completed: ${result.status.name} '
                '(score ${result.scoreRaw ?? '-'})',
              ),
            ),
          );
        },
        onError: (e) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: ${e.message}')));
        },
      ),
    );
  }
}
