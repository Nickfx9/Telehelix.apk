import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:afya_connect/main.dart';

void main() {
  testWidgets('SplashScreen displays Afya Connect text', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AfyaConnectApp());
    expect(find.text('Afya Connect'), findsOneWidget);
    expect(find.byIcon(Icons.medical_services), findsOneWidget);
    expect(find.text('Your Health, Connected'), findsOneWidget);
  });
}
