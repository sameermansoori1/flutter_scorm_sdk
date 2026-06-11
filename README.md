# flutter_scorm_sdk

A complete Flutter SCORM runtime SDK. Load, play, track, resume and report
SCORM content inside an **in-app WebView**, exactly like a browser-based LMS
(SCORM Cloud, Moodle, Rustici Engine).

> **v1.0** ships full **SCORM 1.2** support. SCORM 2004 is scaffolded and lands
> in v1.5.

## Features

- SCORM 1.2 runtime API (`LMSInitialize`, `LMSFinish`, `LMSGetValue`,
  `LMSSetValue`, `LMSCommit`, `LMSGetLastError`, `LMSGetErrorString`,
  `LMSGetDiagnostic`) injected into the page.
- Load packages from a **URL**, a local **`.zip`**, or an **extracted folder**.
- Renders in an in-app WebView (Android WebView / iOS WKWebView).
- Serves content from a local HTTP server so XHR/fetch-based packages
  (Storyline, Captivate, iSpring, Rise) work without `file://` limitations.
- **Resume** from the exact last position (`suspend_data`, `lesson_location`,
  status and scores restored; `entry` flipped to `resume`).
- Progress, completion, score and session-time tracking with callbacks.
- Pluggable storage via `ScormStorageProvider` (SharedPreferences provided;
  bring your own Hive / SQLite / REST / Firebase).
- Optional debug console that logs every runtime API call.

## How it works

```
ScormPlayer
  -> PackageLoader      (download / unzip / parse imsmanifest.xml)
  -> LocalContentServer (shelf_static on http://127.0.0.1:{port})
  -> InAppWebView       (inject SCORM API at document-start)
  -> RuntimeApiBridge   (JS calls -> CMI State Engine)
  -> ProgressEngine     (callbacks) + ResumeEngine (persist via storage)
```

`LMSGetValue` must return **synchronously**, but JS↔Dart calls are async. The
SDK keeps a shadow copy of the CMI data model in JavaScript (seeded from the
restored state and mirrored to same-origin `sessionStorage`), so reads are
instant while writes are forwarded to Dart for persistence.

## Getting started

Add the dependency:

```yaml
dependencies:
  flutter_scorm_sdk: ^1.0.0
```

### Platform configuration

The local content server runs on `http://127.0.0.1`, so allow cleartext to
localhost.

**Android** (`android/app/src/main/AndroidManifest.xml`):

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<application android:usesCleartextTraffic="true" ...>
```

**iOS** (`ios/Runner/Info.plist`):

```xml
<key>NSAppTransportSecurity</key>
<dict>
  <key>NSAllowsLocalNetworking</key>
  <true/>
</dict>
```

iOS deployment target must be **13.0+** (required by `flutter_inappwebview`).

## Usage

```dart
import 'package:flutter_scorm_sdk/flutter_scorm_sdk.dart';

ScormPlayer(
  packageUrl: 'https://example.com/course.zip', // or packageFile / packageDirectory
  debugMode: true,
  onLoaded: (manifest) => print('Loaded ${manifest.title}'),
  onProgress: (p) => print('Status: ${p.status} score: ${p.scoreRaw}'),
  onCompleted: (result) => print('Done: ${result.status} passed=${result.passed}'),
  onError: (e) => print('Error: ${e.message}'),
);
```

By default state is persisted with `SharedPreferences`, keyed by the manifest
identifier. Supply your own provider:

```dart
class MyApiStorage implements ScormStorageProvider {
  @override
  Future<Map<String, String>?> load() async { /* GET */ }
  @override
  Future<void> save(Map<String, String> state) async { /* POST */ }
  @override
  Future<void> clear() async { /* DELETE */ }
}

ScormPlayer(packageUrl: url, storageProvider: MyApiStorage());
```

## Supported CMI keys (SCORM 1.2)

`cmi.core.lesson_location`, `cmi.core.lesson_status`, `cmi.core.score.raw`
(`min`/`max`), `cmi.core.session_time`, `cmi.core.total_time`,
`cmi.suspend_data`, plus the read-only core/launch elements and `_children`
keywords.

## Example

A runnable app lives in [`example/`](example/). Run it with `flutter run` and
load a SCORM 1.2 `.zip` by URL or from local storage.

## Roadmap

- **1.0** SCORM 1.2, resume, local storage (this release)
- **1.5** SCORM 2004
- **2.0** Analytics, offline mode, debug console
- **3.0** Web support, LRS / xAPI bridge

## License

See [LICENSE](LICENSE).
