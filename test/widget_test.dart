import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vektorkit_pro/features/auth/presentation/screens/welcome_screen.dart';

void main() {
  testWidgets('renders provider welcome actions', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));

    expect(find.text('VektorKite Pro'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Create Provider Account'), findsOneWidget);
  });
}
