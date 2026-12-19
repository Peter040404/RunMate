import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/screens/auth_gate.dart';

void main() {
  testWidgets('AuthGate shows sign-in experience before app content', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          authStateChanges: Stream<User?>.value(null),
          signedOutBuilder: (_) => const Scaffold(
            body: Text('Sign in to continue'),
          ),
          signedInBuilder: (_) => const Scaffold(body: Text('Home')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
  });
}
