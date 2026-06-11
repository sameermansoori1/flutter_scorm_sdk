import 'package:flutter_scorm_sdk/flutter_scorm_sdk.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CmiScorm12', () {
    late CmiScorm12 model;

    setUp(() => model = CmiScorm12());

    test('default lesson_status is "not attempted"', () {
      expect(model.getValue('cmi.core.lesson_status'), 'not attempted');
    });

    test('stores and reads a valid value', () {
      expect(model.setValue('cmi.core.lesson_location', 'page-3'), isTrue);
      expect(model.getValue('cmi.core.lesson_location'), 'page-3');
      expect(model.lastError, ScormError.noError);
      expect(model.isDirty, isTrue);
    });

    test('rejects writing read-only elements with error 403', () {
      expect(model.setValue('cmi.core.total_time', '00:10:00'), isFalse);
      expect(model.lastError, ScormError.elementReadOnly);
    });

    test('rejects reading write-only elements with error 404', () {
      expect(model.getValue('cmi.core.exit'), '');
      expect(model.lastError, ScormError.elementWriteOnly);
    });

    test('keyword elements expose _children', () {
      expect(model.getValue('cmi.core.score._children'), 'raw,min,max');
    });

    test('validates lesson_status enum', () {
      expect(model.setValue('cmi.core.lesson_status', 'completed'), isTrue);
      expect(model.setValue('cmi.core.lesson_status', 'bogus'), isFalse);
      expect(model.lastError, ScormError.incorrectDataType);
    });

    test('validates score.raw is numeric', () {
      expect(model.setValue('cmi.core.score.raw', '88'), isTrue);
      expect(model.setValue('cmi.core.score.raw', 'abc'), isFalse);
    });

    test('serialize / restore round-trips and flips entry to resume', () {
      model.setValue('cmi.core.lesson_location', 'page-7');
      model.setValue('cmi.suspend_data', 'state-blob');
      final json = model.toJson();

      final restored = CmiScorm12()..loadFrom(json);
      expect(restored.getValue('cmi.core.lesson_location'), 'page-7');
      expect(restored.getValue('cmi.suspend_data'), 'state-blob');
      expect(restored.getValue('cmi.core.entry'), 'resume');
      expect(restored.isDirty, isFalse);
    });

    test('commitSessionTimeToTotal accumulates total_time', () {
      model.setValue('cmi.core.session_time', '00:05:30.00');
      model.commitSessionTimeToTotal();
      expect(model.getValue('cmi.core.total_time'), '00:05:30.00');
    });
  });

  group('ScormTime', () {
    test('parses and formats timespans symmetrically', () {
      final d = ScormTime.parseTimespan('01:02:03.50');
      expect(d.inSeconds, 3723);
      expect(ScormTime.formatTimespan(d), '01:02:03.50');
    });

    test('handles empty / malformed input', () {
      expect(ScormTime.parseTimespan(''), Duration.zero);
      expect(ScormTime.parseTimespan('garbage'), Duration.zero);
    });
  });
}
