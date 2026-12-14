// Smoke test aplikasi X-ONXY: memastikan aplikasi dapat dibangun dan
// memakai tema default Ramadhan × Modern.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:xonxy/core/theme/app_theme.dart';
import 'package:xonxy/main.dart';

void main() {
  testWidgets('Aplikasi X-ONXY dapat dirender dengan tema default',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(AppThemeController.current.id, 'MODERN_RAMADHAN_2026');
  });
}
