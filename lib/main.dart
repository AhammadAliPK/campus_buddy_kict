import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/shell_screen.dart';
import 'package:campus_buddy_kict/screens/about_screen.dart';
import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';  



void main() => runApp(const CampusBuddyKictApp());
class CampusBuddyKictApp extends StatelessWidget{
  const CampusBuddyKictApp({super.key});

  @override
  Widget build(BuildContext context){
    return MaterialApp(
      title: 'Campus Buddy KICT',

      routes:{ 
        '/about':(context) => const AboutScreen(),
      },

      home: const ShellScreen(),

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      
      
    );
  }
}
