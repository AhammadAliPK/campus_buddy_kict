import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Week 12: one screen, two modes — sign in and create account. It never
/// navigates: success changes the auth stream and the AuthGate in main.dart
/// swaps this screen for the app.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController(); // homework 1
  bool _isSignUp = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Cheap local checks first — no network trip to learn the email is bad.
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_isSignUp) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
      }
      // no navigation! the stream flips the app (AuthGate)
    } on FirebaseAuthException catch (e) {
      // Step 10: users see sentences, never codes. The form stays filled.
      setState(() => _error = switch (e.code) {
            'invalid-email' => 'That email looks wrong.',
            'invalid-credential' ||
            'wrong-password' ||
            'user-not-found' =>
              'Email or password is incorrect.',
            'email-already-in-use' => 'Account exists — sign in instead.',
            'weak-password' => 'Password needs 6+ characters.',
            'network-request-failed' => 'No connection — try again.',
            'user-disabled' => 'This account is disabled.',
            'too-many-requests' =>
              'Too many tries — wait a minute, then try again.',
            _ => 'Failed (${e.code})',
          });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Homework 2: returns null while busy, which also greys the button out.
  VoidCallback? get _toggleMode => _busy
      ? null
      : () => setState(() {
            _isSignUp = !_isSignUp;
            _error = null;
            _confirmCtrl.clear();
          });

  @override
  Widget build(BuildContext context) {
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
                  Text(_isSignUp ? 'Create account' : 'Welcome back',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.mail_outline)),
                    validator: (v) => (v?.trim().contains('@') ?? false)
                        ? null
                        : 'Enter a valid email',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock_outline)),
                    validator: (v) =>
                        (v?.length ?? 0) < 6 ? '6+ characters' : null,
                  ),
                  // Homework 1: confirm password, sign-up mode only.
                  if (_isSignUp) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirmCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                          labelText: 'Confirm password',
                          prefixIcon: Icon(Icons.lock_reset)),
                      validator: (v) => v == _passwordCtrl.text
                          ? null
                          : 'Passwords do not match',
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 20),
                  // _busy disables the button: double taps can't make two
                  // accounts.
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : Text(_isSignUp ? 'Sign up' : 'Sign in'),
                  ),
                  TextButton(
                    onPressed: _toggleMode,
                    child: Text(_isSignUp
                        ? 'Have an account? Sign in'
                        : 'New here? Create an account'),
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
