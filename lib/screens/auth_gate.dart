import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'account_screen.dart';
import 'home_screen.dart';

class AuthGate extends StatelessWidget {
  final Stream<User?>? authStateChanges;
  final WidgetBuilder? signedOutBuilder;
  final WidgetBuilder? signedInBuilder;

  const AuthGate({
    super.key,
    this.authStateChanges,
    this.signedOutBuilder,
    this.signedInBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authStateChanges ?? FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null || user.isAnonymous) {
          return signedOutBuilder?.call(context) ??
              const AccountScreen(entryMode: true);
        }
        return signedInBuilder?.call(context) ?? const HomeScreen();
      },
    );
  }
}
