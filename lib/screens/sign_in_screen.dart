
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _isSignUp = false;
  bool _busy = false;
  bool _obscurePassword = true;

  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // Firebase authentication
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_isSignUp) {
        // Create a new account
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
      } else {
        // Sign in with an existing account
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
      }

      // No navigation required!
      // AuthGate automatically opens Campus Buddy KICT.
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = switch (e.code) {
          'invalid-email' =>
            'That email address looks incorrect.',

          'invalid-credential' ||
          'wrong-password' ||
          'user-not-found' =>
            'Email or password is incorrect.',

          'email-already-in-use' =>
            'This account already exists. Please sign in.',

          'weak-password' =>
            'Your password needs at least 6 characters.',

          'network-request-failed' =>
            'No connection. Please try again.',

          'too-many-requests' =>
            'Too many attempts. Please try again later.',

          _ => 'Something went wrong (${e.code}).',
        };
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'An unexpected error occurred. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const turquoise = Color(0xFF009FA3);
    const darkTurquoise = Color(0xFF007C80);

    return Scaffold(
      backgroundColor: const Color(0xFFF4FAFA),

      appBar: AppBar(
        title: const Text('Campus Buddy KICT'),
        backgroundColor: Colors.white,
        foregroundColor: darkTurquoise,
        elevation: 0,
      ),

      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 420,
            ),

            child: Form(
              key: _formKey,

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,

                children: [
                  // App logo / icon
                  Center(
                    child: Container(
                      height: 85,
                      width: 85,
                      decoration: BoxDecoration(
                        color: turquoise.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(25),
                      ),

                      child: const Icon(
                        Icons.school_rounded,
                        size: 48,
                        color: turquoise,
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  // Welcome title
                  Text(
                    _isSignUp
                        ? 'Create your account'
                        : 'Welcome back!',

                    textAlign: TextAlign.center,

                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: darkTurquoise,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    _isSignUp
                        ? 'Join Campus Buddy KICT and stay organised.'
                        : 'Sign in to continue to Campus Buddy KICT.',

                    textAlign: TextAlign.center,

                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Email field
                  TextFormField(
                    controller: _emailCtrl,

                    keyboardType: TextInputType.emailAddress,

                    decoration: const InputDecoration(
                      labelText: 'Email address',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),

                    validator: (value) {
                      final email = value?.trim() ?? '';

                      if (!email.contains('@') ||
                          email.endsWith('@')) {
                        return 'Please enter a valid email address';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Password field
                  TextFormField(
                    controller: _passwordCtrl,

                    obscureText: _obscurePassword,

                    decoration: InputDecoration(
                      labelText: 'Password',

                      prefixIcon: const Icon(Icons.lock_outline),

                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },

                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),

                    validator: (value) {
                      if ((value?.length ?? 0) < 6) {
                        return 'Password must have at least 6 characters';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Error message
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),

                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),

                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Sign in / Sign up button
                  SizedBox(
                    height: 52,

                    child: FilledButton(
                      onPressed: _busy ? null : _submit,

                      style: FilledButton.styleFrom(
                        backgroundColor: turquoise,
                        foregroundColor: Colors.white,

                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),

                      child: _busy
                          ? const SizedBox(
                              height: 22,
                              width: 22,

                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isSignUp ? 'Create Account' : 'Sign In',

                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Switch between sign in and sign up
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () {
                            setState(() {
                              _isSignUp = !_isSignUp;
                              _error = null;
                            });
                          },

                    child: Text(
                      _isSignUp
                          ? 'Already have an account? Sign in'
                          : "Don't have an account? Create one",

                      style: const TextStyle(
                        color: darkTurquoise,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Campus Buddy KICT • Your campus companion',

                    textAlign: TextAlign.center,

                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade500,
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
