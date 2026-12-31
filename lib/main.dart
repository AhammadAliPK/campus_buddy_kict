import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/shell_screen.dart';   // so main.dart knows ShellScreen
import 'package:campus_buddy_kict/screens/about_screen.dart';

void main() => runApp(const CampusBuddyKictApp());              // start the app                                                      

class CampusBuddyKictApp extends StatelessWidget {
   const CampusBuddyKictApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Buddy KICT',
      debugShowCheckedModeBanner: false,    // remove the debug banner in the top right corner of the app
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),    // use a seed color to generate a color scheme for the app
      ),
      home: const ShellScreen(),  // the app now opens on the shell (with the bottom bar)
      routes: {                                       // define the routes for the app, which are used to navigate between different screens
        '/about': (context) => const AboutScreen(),   // when the user navigates to the /about route, the AboutScreen widget will be displayed
      },
    );
  }
}