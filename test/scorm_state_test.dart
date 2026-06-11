import 'package:flutter_scorm_sdk/flutter_scorm_sdk.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScormState', () {
    test('maps friendly fields to CMI keys (only non-null)', () {
      const state = ScormState(
        lessonLocation: 'page-7',
        suspendData: 'blob',
        lessonStatus: ScormLessonStatus.incomplete,
        scoreRaw: 42,
      );
      final map = state.toScorm12Map();
      expect(map['cmi.core.lesson_location'], 'page-7');
      expect(map['cmi.suspend_data'], 'blob');
      expect(map['cmi.core.lesson_status'], 'incomplete');
      expect(map['cmi.core.score.raw'], '42');
      expect(map.containsKey('cmi.core.score.min'), isFalse);
    });

    test('round-trips through fromScorm12Map', () {
      const original = ScormState(
        lessonLocation: 'p9',
        lessonStatus: ScormLessonStatus.passed,
        scoreRaw: 87.5,
      );
      final restored = ScormState.fromScorm12Map(original.toScorm12Map());
      expect(restored.lessonLocation, 'p9');
      expect(restored.lessonStatus, ScormLessonStatus.passed);
      expect(restored.scoreRaw, 87.5);
    });

    test('injected state resumes through a storage provider', () async {
      final provider = InMemoryStorageProvider.fromState(
        const ScormState(lessonLocation: 'page-3', suspendData: 'x'),
      );
      final model = CmiScorm12();
      final resumed = await ResumeEngine(provider).restore(model);
      expect(resumed, isTrue);
      expect(model.getValue('cmi.core.lesson_location'), 'page-3');
      expect(model.getValue('cmi.core.entry'), 'resume');
    });
  });
}
