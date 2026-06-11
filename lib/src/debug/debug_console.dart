import 'package:flutter/material.dart';

/// A single timestamped debug log entry.
class ScormLogEntry {
  /// Creates a log entry.
  ScormLogEntry(this.message) : time = DateTime.now();

  /// The logged message (e.g. `SetValue("cmi.core.score.raw", "80") => true`).
  final String message;

  /// When the entry was recorded.
  final DateTime time;

  String get _timestamp =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}:'
      '${time.second.toString().padLeft(2, '0')}';

  @override
  String toString() => '[$_timestamp] $message';
}

/// Module 10 - Debug Console controller.
///
/// Collects runtime API calls (`Initialize`, `GetValue`, `SetValue`, `Commit`,
/// `Finish`) for integration testing. Feed it from the runtime bridge's `onLog`.
class ScormDebugController extends ChangeNotifier {
  final List<ScormLogEntry> _entries = [];

  /// Immutable view of the recorded entries.
  List<ScormLogEntry> get entries => List.unmodifiable(_entries);

  /// Appends a log [line].
  void log(String line) {
    _entries.add(ScormLogEntry(line));
    if (_entries.length > 500) _entries.removeAt(0);
    notifyListeners();
  }

  /// Clears all entries.
  void clear() {
    _entries.clear();
    notifyListeners();
  }
}

/// A simple overlay panel that renders [ScormDebugController] entries.
class ScormDebugConsole extends StatelessWidget {
  /// Creates a debug console panel.
  const ScormDebugConsole({super.key, required this.controller});

  /// The controller whose entries are displayed.
  final ScormDebugController controller;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.85),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  const Text(
                    'SCORM Debug Console',
                    style: TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: controller.clear,
                    child: const Text('Clear'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Colors.white24),
            Expanded(
              child: AnimatedBuilder(
                animation: controller,
                builder: (context, _) {
                  final entries = controller.entries;
                  return ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: entries.length,
                    itemBuilder: (context, i) => Text(
                      entries[i].toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
