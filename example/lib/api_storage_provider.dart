import 'dart:convert';

import 'package:flutter_scorm_sdk/flutter_scorm_sdk.dart';
import 'package:http/http.dart' as http;

/// Example [ScormStorageProvider] that loads/saves learner progress from your
/// own backend API.
///
/// This is how you "inject progress from the API": the SDK calls [load] before
/// launching the course and seeds the runtime with whatever you return, so the
/// course resumes from exactly that point. When the learner makes progress the
/// SDK calls [save] (on Commit / Finish / app-pause) and you POST it back.
///
/// Adapt the request/response mapping to match your API. This sample assumes:
///
/// ```
/// GET  {baseUrl}/progress/{courseId}
///   -> { "location": "page-7", "suspendData": "...", "status": "incomplete", "score": 42 }
///
/// POST {baseUrl}/progress/{courseId}
///   <- { "location": "...", "suspendData": "...", "status": "...", "score": .. }
/// ```
class ApiStorageProvider implements ScormStorageProvider {
  ApiStorageProvider({
    required this.baseUrl,
    required this.courseId,
    this.authToken,
  });

  final String baseUrl;
  final String courseId;
  final String? authToken;

  Uri get _endpoint => Uri.parse('$baseUrl/progress/$courseId');

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      };

  @override
  Future<Map<String, String>?> load() async {
    final res = await http.get(_endpoint, headers: _headers);
    if (res.statusCode != 200 || res.body.isEmpty) return null;

    final json = jsonDecode(res.body) as Map<String, dynamic>;

    // Map YOUR API's progress fields into a ScormState, then to the CMI map
    // the SDK understands. (If your API already stores raw cmi.* keys, you can
    // skip ScormState and return them directly.)
    final state = ScormState(
      lessonLocation: json['location'] as String?,
      suspendData: json['suspendData'] as String?,
      lessonStatus: json['status'] == null
          ? null
          : ScormLessonStatus.parse(json['status'] as String),
      scoreRaw: (json['score'] as num?)?.toDouble(),
    );
    return state.toScorm12Map();
  }

  @override
  Future<void> save(Map<String, String> cmiState) async {
    // Translate the raw CMI map back into your API's progress shape.
    final state = ScormState.fromScorm12Map(cmiState);
    final body = {
      'location': state.lessonLocation,
      'suspendData': state.suspendData,
      'status': state.lessonStatus?.scormValue,
      'score': state.scoreRaw,
    };
    await http.post(_endpoint, headers: _headers, body: jsonEncode(body));
  }

  @override
  Future<void> clear() async {
    await http.delete(_endpoint, headers: _headers);
  }
}
