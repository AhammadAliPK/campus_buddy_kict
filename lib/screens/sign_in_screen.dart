import 'package:flutter/material.dart';                         // load Flutter widgets
import 'package:firebase_auth/firebase_auth.dart';              // so this file knows FirebaseAuth and FirebaseAuthException

class SignInScreen extends StatefulWidget {                     // Stateful, because the mode, the spinner and the error change
  const SignInScreen({super.key});                              // the constructor. main.dart uses it

  @override
  State<SignInScreen> createState() => _SignInScreenState();    // connect to the State class below
}

class _SignInScreenState extends State<SignInScreen> {          // holds everything that can change
  final _formKey = GlobalKey<FormState>();                      // Step 8: the remote control for the Form (similar to note editor)
  final _emailCtrl = TextEditingController();                   // holds what is typed in the email box
  final _passwordCtrl = TextEditingController();                // holds what is typed in the password box
  bool _isSignUp = false;                                       // false = "Sign in" mode, true = "Create account" mode
  bool _busy = false;                                           // true = waiting for Firebase, so the button is switched off
  String? _error;                                               // the error message to show. null = no error

  @override
  void dispose() {                                              // runs when this screen is removed
    _emailCtrl.dispose();                                       // free the email controller's memory
    _passwordCtrl.dispose();                                    // free the password controller's memory
    super.dispose();                                            // Flutter's own cleanup, always last
  }

  Future<void> _submit() async {                                // Step 9: runs when the big button is tapped
    if (!_formKey.currentState!.validate()) return;             // check the fields first. If something is wrong, stop here
    setState(() {                                               // redraw with…
      _busy = true;                                             // …the button off and a spinner on it. WITHOUT this: a double tap could send twice
      _error = null;                                            // …and the old error gone
    });
    try {                                                       // try this, because it can fail (wrong password or no internet)
      if (_isSignUp) {                                          // "Create account" mode?
        await FirebaseAuth.instance.createUserWithEmailAndPassword( // ask Firebase to make a new account (this also signs you in)
          email: _emailCtrl.text.trim(),                        // the email, without extra spaces
          password: _passwordCtrl.text,                         // the password, exactly as typed (a space can be part of it)
        );
      } else {                                                  // "Sign in" mode
        await FirebaseAuth.instance.signInWithEmailAndPassword( // ask Firebase to sign in to an existing account
          email: _emailCtrl.text.trim(),                        // the email, without extra spaces
          password: _passwordCtrl.text,                         // the password, exactly as typed
        );
      }
      // no navigation! the stream flips the app (AuthGate)
    } on FirebaseAuthException catch (e) {                      // Firebase said no. e.code = a short tag for the reason
      setState(() => _error = switch (e.code) {                 // Step 10: turn the tag into a normal sentence
            'invalid-email' => 'That email looks wrong.',       // the email format is wrong
            'invalid-credential' ||                             // || = "or". These three tags…
            'wrong-password' ||                                 // …all give…
            'user-not-found' => 'Email or password is incorrect.', // …the same message
            'email-already-in-use' => 'Account exists — sign in instead.', // someone already signed up with this email
            'weak-password' => 'Password needs 6+ characters.', // the password is too short
            'network-request-failed' => 'No connection — try again.', // no internet
            _ => 'Failed (${e.code})',                          // _ = anything else. WITHOUT this: red error, because not every case is covered
          });
    } finally {                                                 // runs every time, whether it worked or failed
      if (mounted) setState(() => _busy = false);               // turn the button back on. mounted = only if this screen is still open
    }
  }

  @override
  Widget build(BuildContext context) {                          // Step 11: draws the screen
    return Scaffold(                                            // the basic page
      appBar: AppBar(title: const Text('Campus Buddy KICT')),   // the top bar
      body: Center(                                             // put the form in the middle
        child: SingleChildScrollView(                           // lets it scroll. WITHOUT this: overflow stripes can appear when the keyboard opens
          padding: const EdgeInsets.all(24),                    // 24 pixels of space around the form
          child: ConstrainedBox(                                // sets a size limit
            constraints: const BoxConstraints(maxWidth: 420),   // never wider than 420, so it looks fine on a tablet too
            child: Form(                                        // groups the fields so they can be checked together
              key: _formKey,                                    // links this Form to the remote control above
              child: Column(                                    // stacks everything from top to bottom
                crossAxisAlignment: CrossAxisAlignment.stretch, // makes every item as wide as the form
                children: [                                     // the items
                  Text(_isSignUp ? 'Create account' : 'Welcome back', // the title depends on the mode
                      style: Theme.of(context).textTheme.headlineMedium), // big heading style
                  const SizedBox(height: 20),                   // a gap
                  TextFormField(                                // Step 12: the email box
                    controller: _emailCtrl,                     // its text lives in _emailCtrl
                    keyboardType: TextInputType.emailAddress,   // shows the keyboard with @ on it
                    decoration: const InputDecoration(          // how it looks
                        labelText: 'Email',                     // its label
                        prefixIcon: Icon(Icons.mail_outline)),  // a small envelope on the left
                    validator: (v) => (v?.trim().contains('@') ?? false) // does it contain an @ ?
                        ? null                                  // yes → fine
                        : 'Enter a valid email',                // no → show this error
                  ),
                  const SizedBox(height: 12),                   // a gap
                  TextFormField(                                // the password box
                    controller: _passwordCtrl,                  // its text lives in _passwordCtrl
                    obscureText: true,                          // shows dots instead of letters when typing the password. WITHOUT this: anyone nearby can read it
                    decoration: const InputDecoration(          // how it looks
                        labelText: 'Password',                  // its label
                        prefixIcon: Icon(Icons.lock_outline)),  // a small lock on the left
                    validator: (v) =>                           // the rule for the password
                        (v?.length ?? 0) < 6 ? '6+ characters' : null, // shorter than 6 → error. Firebase refuses those anyway
                  ),
                  if (_error != null) ...[                      // Step 13: only if there is an error, add these two items
                    const SizedBox(height: 12),                 // a gap
                    Text(_error!,                               // the error sentence. ! = we just checked it isn't null
                        style: TextStyle(                       // its style…
                            color: Theme.of(context).colorScheme.error)), // …the app's red error colour
                  ],
                  const SizedBox(height: 20),                   // a gap
                  FilledButton(                                 // the big button: "Sign in" or "Sign up"
                    onPressed: _busy ? null : _submit,          // waiting for Firebase? null = can't be tapped. Otherwise a tap runs _submit
                    child: _busy                                // waiting for Firebase?
                        ? const SizedBox(height: 20, width: 20, // if yes → a small 20 x 20 box
                            child: CircularProgressIndicator(   // with a spinning circle inside, so the user knows it's working
                                strokeWidth: 2, color: Colors.white)) // a thin, white circle
                        : Text(_isSignUp ? 'Sign up' : 'Sign in'), // if no → show words: "Sign up" for a new account, "Sign in" for an existing one
                  ),
                  TextButton(                                   // the small button that switches between signing in and creating an account
                    onPressed: () => setState(                  // when tapped, change the values below and redraw the screen
                        () { _isSignUp = !_isSignUp; _error = null; }), // switch to the other form, and remove any red error message
                    child: Text(_isSignUp                       // is the "Create account" form showing?
                        ? 'Have an account? Sign in'            // yes → offer to go to sign in
                        : 'New here? Create an account'),       // no → offer to create an account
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