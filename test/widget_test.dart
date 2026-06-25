import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:logcat_gui/main.dart';

void main() {
  testWidgets('App renders toolbar', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: LogcatApp()));
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
