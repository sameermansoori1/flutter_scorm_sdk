import 'dart:convert';

import 'scorm_version.dart';

/// Name of the flutter_inappwebview JS handler the injected API talks to.
const String kScormJsHandler = 'scormBridge';

/// Builds the JavaScript that defines the SCORM runtime API inside the WebView.
///
/// The script must be injected **at document start** so the content can find
/// `window.API` (SCORM 1.2) / `window.API_1484_11` (SCORM 2004) before it runs.
///
/// A complete shadow copy of the data model lives in JS so that `GetValue`
/// answers **synchronously** (as SCORM requires), while writes are forwarded to
/// Dart asynchronously via `callHandler`.
String buildScormApiJs({
  required Map<String, String> seed,
  required ScormVersion version,
  required bool debug,
}) {
  final seedJson = jsonEncode(seed);
  final is2004 = version == ScormVersion.scorm2004;
  final globalName = version.apiGlobalName;

  // SCORM 1.2 read-only keywords and elements (kept in sync with CmiScorm12).
  const keywords = {
    'cmi.core._children':
        'student_id,student_name,lesson_location,credit,lesson_status,entry,score,total_time,lesson_mode,exit,session_time',
    'cmi.core.score._children': 'raw,min,max',
    'cmi.objectives._children': 'id,score,status',
    'cmi.objectives._count': '0',
    'cmi.interactions._children':
        'id,objectives,time,type,correct_responses,weighting,student_response,result,latency',
    'cmi.interactions._count': '0',
    'cmi.student_data._children':
        'mastery_score,max_time_allowed,time_limit_action',
  };
  const readOnly = [
    'cmi.core.student_id',
    'cmi.core.student_name',
    'cmi.core.credit',
    'cmi.core.entry',
    'cmi.core.total_time',
    'cmi.core.lesson_mode',
    'cmi.launch_data',
    'cmi.comments_from_lms',
  ];
  const writeOnly = ['cmi.core.exit', 'cmi.core.session_time'];

  final keywordsJson = jsonEncode(keywords);
  final readOnlyJson = jsonEncode({for (final k in readOnly) k: true});
  final writeOnlyJson = jsonEncode({for (final k in writeOnly) k: true});

  // The 1.2 vs 2004 method-name mapping. The handler "method" sent to Dart is
  // version-agnostic (Initialize/Terminate/GetValue/SetValue/Commit).
  final initFn = is2004 ? 'Initialize' : 'LMSInitialize';
  final finishFn = is2004 ? 'Terminate' : 'LMSFinish';
  final getFn = is2004 ? 'GetValue' : 'LMSGetValue';
  final setFn = is2004 ? 'SetValue' : 'LMSSetValue';
  final commitFn = is2004 ? 'Commit' : 'LMSCommit';
  final lastErrFn = is2004 ? 'GetLastError' : 'LMSGetLastError';
  final errStrFn = is2004 ? 'GetErrorString' : 'LMSGetErrorString';
  final diagFn = is2004 ? 'GetDiagnostic' : 'LMSGetDiagnostic';

  return '''
(function() {
  if (window.__flutterScormInjected) { return; }
  window.__flutterScormInjected = true;

  var DEBUG = $debug;
  var seed = $seedJson;
  // Persist the working copy in same-origin sessionStorage so in-session writes
  // survive full-page navigations between SCOs/pages (all served from one
  // origin). Falls back to the Dart-provided seed on first load / resume.
  var data;
  try {
    var stored = window.sessionStorage.getItem('__flutterScormData');
    data = stored ? JSON.parse(stored) : seed;
  } catch (e) { data = seed; }
  function persistLocal() {
    try { window.sessionStorage.setItem('__flutterScormData', JSON.stringify(data)); } catch (e) {}
  }
  var keywords = $keywordsJson;
  var readOnly = $readOnlyJson;
  var writeOnly = $writeOnlyJson;
  var errorCode = 0;
  var initialized = false;
  var terminated = false;

  var errorStrings = {
    "0": "No error",
    "101": "General exception",
    "201": "Invalid argument error",
    "202": "Element cannot have children",
    "203": "Element not an array - cannot have count",
    "301": "Not initialized",
    "401": "Not implemented error",
    "402": "Invalid set value, element is a keyword",
    "403": "Element is read only",
    "404": "Element is write only",
    "405": "Incorrect data type"
  };

  function log() {
    if (DEBUG && window.console) {
      try { console.log.apply(console, ['[SCORM]'].concat([].slice.call(arguments))); } catch (e) {}
    }
  }

  var queue = [];
  function flush() {
    if (window.flutter_inappwebview && window.flutter_inappwebview.callHandler) {
      while (queue.length) {
        var item = queue.shift();
        try { window.flutter_inappwebview.callHandler('$kScormJsHandler', item.method, item.payload); } catch (e) {}
      }
      return true;
    }
    return false;
  }
  function notify(method, payload) {
    queue.push({ method: method, payload: payload || {} });
    if (!flush()) {
      var tries = 0;
      var timer = setInterval(function () {
        tries++;
        if (flush() || tries > 50) { clearInterval(timer); }
      }, 50);
    }
  }

  function initialize() {
    initialized = true; terminated = false; errorCode = 0;
    persistLocal();
    log('Initialize'); notify('Initialize', {});
    return "true";
  }
  function finish() {
    if (initialized) { notify('Finish', {}); }
    initialized = false; terminated = true; errorCode = 0;
    log('Finish');
    return "true";
  }
  function getValue(element) {
    errorCode = 0;
    if (keywords.hasOwnProperty(element)) { return keywords[element]; }
    if (writeOnly.hasOwnProperty(element)) { errorCode = 404; return ""; }
    var v = data.hasOwnProperty(element) ? data[element] : "";
    if (v === null || v === undefined) { v = ""; }
    log('GetValue', element, '=>', v);
    return "" + v;
  }
  function setValue(element, value) {
    errorCode = 0;
    if (keywords.hasOwnProperty(element)) { errorCode = 403; return "false"; }
    if (readOnly.hasOwnProperty(element)) { errorCode = 403; return "false"; }
    data[element] = "" + value;
    persistLocal();
    log('SetValue', element, value);
    notify('SetValue', { element: element, value: "" + value });
    return "true";
  }
  function commit() {
    errorCode = 0;
    log('Commit'); notify('Commit', {});
    return "true";
  }
  function getLastError() { return "" + errorCode; }
  function getErrorString(code) { return errorStrings["" + code] || "Unknown error"; }
  function getDiagnostic(code) { return errorStrings["" + code] || ""; }

  var api = {};
  api.$initFn = initialize;
  api.$finishFn = finish;
  api.$getFn = getValue;
  api.$setFn = setValue;
  api.$commitFn = commit;
  api.$lastErrFn = getLastError;
  api.$errStrFn = getErrorString;
  api.$diagFn = getDiagnostic;

  window.$globalName = api;
  try { if (window.parent) { window.parent.$globalName = api; } } catch (e) {}
  try { if (window.top) { window.top.$globalName = api; } } catch (e) {}

  log('SCORM API injected ($globalName)');
})();
''';
}
