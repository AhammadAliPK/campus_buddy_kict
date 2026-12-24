import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.auth});

  final FirebaseAuth auth;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailCtrl = TextEditingController();

  final _passwordCtrl = TextEditingController();

  final _confirmCtrl = TextEditingController();

  bool _isSignUp = false;
  bool _busy = false;

  String? _error;

  // Optional Assignment 9: Google sign-in.
  static const _webClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  static Future<void>? _initialiseGoogle;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();

    super.dispose();
  }

  // Change between sign-in and registration.
  void _toggleMode() {
    if (_busy) return;

    _confirmCtrl.clear();
    _passwordCtrl.clear();

    setState(() {
      _isSignUp = !_isSignUp;
      _error = null;
    });
  }

  // Convert Firebase error codes into readable messages.
  String _messageFor(String code) {
    return switch (code) {
      'invalid-email' => 'Enter a valid email address.',

      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => 'Email or password is incorrect.',

      'email-already-in-use' =>
        'This email already has an account. '
            'Try signing in.',

      'weak-password' =>
        'Choose a stronger password '
            'with at least 6 characters.',

      'user-disabled' =>
        'This account is disabled. '
            'Contact your lecturer.',

      'network-request-failed' =>
        'Check your internet connection '
            'and try again.',

      'too-many-requests' =>
        'Too many attempts. '
            'Please wait and try again.',

      'operation-not-allowed' =>
        'Email sign-in is unavailable. '
            'Contact your lecturer.',

      _ =>
        'Could not complete your request. '
            'Please try again.',
    };
  }

  // Week 12: handle email registration and sign-in.
  Future<void> _submit() async {
    if (_busy) return;

    setState(() => _error = null);

    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    setState(() => _busy = true);

    try {
      if (_isSignUp) {
        // Create a new Firebase account.
        await widget.auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        // Sign in using an existing account.
        await widget.auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }

      // AuthGate automatically displays the application.
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          _error = _messageFor(e.code);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not connect. Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // Assignment 9: optional Google authentication.
  Future<void> _googleSignIn() async {
    if (_busy) return;

    if (_webClientId.isEmpty) {
      setState(() {
        _error =
            'Set the Google web client ID '
            'and restart the app.';
      });

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final google = GoogleSignIn.instance;

      await (_initialiseGoogle ??= google.initialize(
        serverClientId: _webClientId,
      ));

      if (!mounted) return;

      final account = await google.authenticate();

      final idToken = account.authentication.idToken;

      if (idToken == null) {
        if (mounted) {
          setState(() {
            _error = 'Check the Google sign-in settings.';
          });
        }

        return;
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);

      await widget.auth.signInWithCredential(credential);
    } on GoogleSignInException catch (e) {
      if (mounted && e.code != GoogleSignInExceptionCode.canceled) {
        setState(() {
          _error =
              'Google sign-in failed. '
              'Check your account and try again.';
        });
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          _error = _messageFor(e.code);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error =
              'Google sign-in is unavailable. '
              'Try email instead.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Campus Buddy KICT')),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),

              child: Form(
                key: _formKey,

                child: Column(
                  key: ValueKey(_isSignUp),

                  crossAxisAlignment: CrossAxisAlignment.stretch,

                  children: [
                    Text(
                      _isSignUp ? 'Create account' : 'Welcome back',

                      style: theme.textTheme.headlineMedium,
                    ),

                    const SizedBox(height: 20),

                    // Email field.
                    TextFormField(
                      controller: _emailCtrl,

                      enabled: !_busy,

                      keyboardType: TextInputType.emailAddress,

                      textInputAction: TextInputAction.next,

                      autocorrect: false,

                      decoration: const InputDecoration(
                        labelText: 'Email',

                        prefixIcon: Icon(Icons.mail_outline),

                        border: OutlineInputBorder(),
                      ),

                      validator: (value) {
                        final email = value?.trim() ?? '';

                        final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

                        return valid.hasMatch(email)
                            ? null
                            : 'Enter a valid email';
                      },
                    ),

                    const SizedBox(height: 14),

                    // Password field.
                    TextFormField(
                      controller: _passwordCtrl,

                      enabled: !_busy,

                      obscureText: true,

                      enableSuggestions: false,

                      autocorrect: false,

                      textInputAction: _isSignUp
                          ? TextInputAction.next
                          : TextInputAction.done,

                      onFieldSubmitted: _isSignUp ? null : (_) => _submit(),

                      decoration: const InputDecoration(
                        labelText: 'Password',

                        prefixIcon: Icon(Icons.lock_outline),

                        border: OutlineInputBorder(),
                      ),

                      validator: (value) {
                        if ((value?.length ?? 0) < 6) {
                          return 'Use at least 6 characters';
                        }

                        return null;
                      },
                    ),

                    // Assignment 9:
                    // Show confirmation during sign-up only.
                    if (_isSignUp) ...[
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _confirmCtrl,

                        enabled: !_busy,

                        obscureText: true,

                        enableSuggestions: false,

                        autocorrect: false,

                        textInputAction: TextInputAction.done,

                        onFieldSubmitted: (_) => _submit(),

                        decoration: const InputDecoration(
                          labelText: 'Confirm password',

                          prefixIcon: Icon(Icons.lock_outline),

                          border: OutlineInputBorder(),
                        ),

                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Confirm your password';
                          }

                          if (value != _passwordCtrl.text) {
                            return 'Passwords do not match';
                          }

                          return null;
                        },
                      ),
                    ],

                    // Display Firebase errors.
                    if (_error != null) ...[
                      const SizedBox(height: 12),

                      Text(
                        _error!,

                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],

                    const SizedBox(height: 20),

                    // Sign-in or sign-up button.
                    FilledButton(
                      onPressed: _busy ? null : _submit,

                      child: _busy
                          ? const SizedBox.square(
                              dimension: 20,

                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_isSignUp ? 'Sign up' : 'Sign in'),
                    ),

                    // Optional Google sign-in.
                    // Visible after Google configuration.
                    if (!_isSignUp && _webClientId.isNotEmpty)
                      OutlinedButton(
                        onPressed: _busy ? null : _googleSignIn,

                        child: const Text('Continue with Google'),
                      ),

                    // Assignment 9:
                    // Disable mode switching while busy.
                    TextButton(
                      onPressed: _busy ? null : _toggleMode,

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
      ),
    );
  }
}
