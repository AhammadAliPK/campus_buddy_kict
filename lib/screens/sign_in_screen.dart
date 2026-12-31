import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Week 12 Steps 6-13: one screen for both signing in and signing up.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController(); // <- ADD (Week 12 HW 1)
  bool _isSignUp = false; // which mode the form is in
  bool _busy = false; // waiting for Firebase
  String? _error; // shown under the fields

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose(); // <- ADD (HW 1)
    super.dispose();
  }

  // Step 9
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final auth = FirebaseAuth.instance;
      final email = _emailCtrl.text.trim();
      final password = _passwordCtrl.text; // not trimmed: spaces count
      if (_isSignUp) {
        await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        await auth.signInWithEmailAndPassword(email: email, password: password);
      }
      // no Navigator here: the AuthGate in main.dart hears the new user
    } on FirebaseAuthException catch (e) {
      if (!mounted) return; // the AuthGate may have replaced this screen
      setState(() => _error = _messageFor(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Step 10: error codes -> words a student understands
  String _messageFor(FirebaseAuthException e) => switch (e.code) {
    'invalid-email' => 'That email looks wrong.',
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Email or password is incorrect.',
    'email-already-in-use' => 'Account exists — sign in instead.',
    'weak-password' => 'Password needs 6+ characters.',
    'network-request-failed' => 'No connection — try again.',
    _ => 'Failed (${e.code})',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Campus Buddy KICT')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _isSignUp ? 'Create account' : 'Welcome back',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 20),
                  // Step 12
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.mail_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Enter a valid email'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.length < 6) ? '6+ characters' : null,
                  ),
                  // <- ADD (HW 1): only when creating an account
                  if (_isSignUp) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirmCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirm password',
                        prefixIcon: Icon(Icons.lock_outline),
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => v == _passwordCtrl.text
                          ? null
                          : 'Passwords do not match',
                    ),
                  ],
                  // Step 13
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_isSignUp ? 'Sign up' : 'Sign in'),
                  ),
                  TextButton(
                    // <- UPDATE (HW 2): null = disabled while Firebase works
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _isSignUp = !_isSignUp;
                            _error = null;
                            _confirmCtrl.clear(); // HW 1: start empty again
                          }),
                    child: Text(
                      _isSignUp
                          ? 'Have an account? Sign in'
                          : 'New here? Create an account',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Week 12 in-class exercise: "Guard the data"
//
// Because student accounts live in Firebase while notes are stored locally in 
// campus_buddy_kict.db, notes do not sync to a second phone and can leak to 
// another student on the same device. Adding an owner_uid column (DB version
// 3 with onUpgrade and WHERE owner_uid = ? filters) fixes sharing and
// preserves offline access, but notes stay trapped on one device. Moving
// notes to Firestore under users/{uid}/notes with owner-only security rules
// lets them follow the student across devices. That adds setup work plus
// cloud limits, privacy considerations, and edit conflicts, so I would use
// Firestore for notes and keep SQLite for device-only data.
// ---------------------------------------------------------------------------
