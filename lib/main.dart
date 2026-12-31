import 'package:flutter/material.dart';                         // loads Flutter widgets
import 'package:campus_buddy_kict/shell_screen.dart';           // so main.dart knows ShellScreen
import 'package:campus_buddy_kict/screens/about_screen.dart';   // so main.dart knows AboutScreen
import 'package:campus_buddy_kict/screens/sign_in_screen.dart'; // so main.dart knows SignInScreen
import 'package:firebase_core/firebase_core.dart';              // so this file knows Firebase
import 'package:firebase_auth/firebase_auth.dart';              // so this file knows FirebaseAuth and User
import 'firebase_options.dart';                                 // so this file knows DefaultFirebaseOptions

Future<void> main() async {                                     // async, because we must wait for Firebase
  WidgetsFlutterBinding.ensureInitialized();                    // get Flutter ready first. WITHOUT this: Firebase crashes at the start
  await Firebase.initializeApp(                                 // connect to Firebase and WAIT until it's done
    options: DefaultFirebaseOptions.currentPlatform,            // use the settings for this phone type, from firebase_options.dart
  );
  runApp(const CampusBuddyKictApp());                           // now start the app
}

class CampusBuddyKictApp extends StatelessWidget {              // the whole app
  const CampusBuddyKictApp({super.key});                        // its constructor

  @override
  Widget build(BuildContext context) {                          // draws the app
    return MaterialApp(                                         // the base of the app: theme, title and pages
      title: 'Campus Buddy KICT',                               // the app's name
      debugShowCheckedModeBanner: false,                        // remove the debug banner in the top right corner
      theme: ThemeData(                                         // the app's colours
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal), // make a colour scheme from teal
      ),
      home: StreamBuilder<User?>(                               // Step 5: the AuthGate. User? = a user, or null if nobody is signed in
        stream: FirebaseAuth.instance.authStateChanges(),       // listen to every sign-in and sign-out
        builder: (context, snapshot) {                          // runs again at each announcement. snapshot = the latest news
          if (snapshot.connectionState == ConnectionState.waiting) { // Firebase hasn't answered yet?
            return const Scaffold(                              // show a plain page…
                body: Center(child: CircularProgressIndicator())); // …with a spinner. WITHOUT this: the sign-in screen can flash up even if you're signed in
          }
          return snapshot.hasData                               // is there a user?
              ? const ShellScreen()                             // yes → the app with the bottom bar
              : const SignInScreen();                           // no → the sign-in screen
        },
      ),
      routes: {                                                 // the named pages
        '/about': (context) => const AboutScreen(),             // '/about' opens the About screen
      },
    );
  }
}