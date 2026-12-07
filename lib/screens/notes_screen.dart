import 'package:flutter/material.dart';

class NotesScreen extends StatelessWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notes')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Notes arrive in Week 11.\nThis tab was the Week 6 homework.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
