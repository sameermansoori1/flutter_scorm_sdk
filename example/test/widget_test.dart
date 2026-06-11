import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:scorm_example/main.dart';

void main() {
  testWidgets('Home page renders load options', (tester) async {
    await tester.pumpWidget(const ScormExampleApp());
    expect(find.text('Open from URL'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });
}
