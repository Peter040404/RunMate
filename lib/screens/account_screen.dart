import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class AccountScreen extends StatefulWidget {
  final bool entryMode;

  const AccountScreen({super.key, this.entryMode = false});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final AuthService auth = AuthService();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool busy = false;
  String? errorMessage;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> submit(bool register) async {
    final email = emailController.text.trim();
    final password = passwordController.text;
    if (!email.contains('@') ||
        !email.substring(email.indexOf('@') + 1).contains('.')) {
      setState(() => errorMessage = 'Enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(
        () => errorMessage = 'Password must contain at least 6 characters.',
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      errorMessage = null;
    });
    try {
      if (register) {
        await auth.registerOrLink(
          email: email,
          password: password,
        );
      } else {
        await auth.signIn(email: email, password: password);
      }
      if (mounted) setState(() {});
      showMessage(register ? 'Account linked and data synced.' : 'Signed in.');
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        setState(() => errorMessage = error.message ?? error.code);
      }
    } on TimeoutException {
      if (mounted) {
        setState(
          () => errorMessage =
              'Firebase took too long to respond. Check your internet connection and try again.',
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => errorMessage = 'Unable to continue: $error');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final User? user = auth.currentUser;
    final bool guest = user == null || user.isAnonymous;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.entryMode,
        title: Text(
          widget.entryMode ? 'Welcome to RunMate' : 'Account & Cloud Sync',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    guest
                        ? (widget.entryMode
                              ? 'Sign in to continue'
                              : 'Account required')
                        : 'Cloud account connected',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    guest
                        ? 'Your account keeps runs, profile data, training plans, '
                              'and AI coaching connected to you.'
                        : user.email ?? 'Signed in',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            enabled: !busy,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: passwordController,
            obscureText: true,
            textInputAction: TextInputAction.done,
            enabled: !busy,
            onSubmitted: (_) {
              if (!busy) submit(false);
            },
            decoration: const InputDecoration(
              labelText: 'Password',
              helperText: 'Use at least 6 characters',
            ),
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.redAccent.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                errorMessage!,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (guest)
            FilledButton.icon(
              onPressed: busy ? null : () => submit(true),
              icon: const Icon(Icons.cloud_done),
              label: Text(
                busy ? 'Please wait...' : 'Create account and keep current data',
              ),
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: busy ? null : () => submit(false),
            icon: const Icon(Icons.login),
            label: Text(busy ? 'Please wait...' : 'Sign in to existing account'),
          ),
          if (!guest) ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      await auth.signOut();
                      if (mounted) setState(() {});
                    },
              child: const Text('Sign out'),
            ),
          ],
        ],
      ),
    );
  }
}
