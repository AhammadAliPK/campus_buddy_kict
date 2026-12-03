import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Campus Buddy KICT\n\n'
          'Built week by week in CSCI 4311 Mobile Application Development, '
          'Kulliyyah of ICT, IIUM.',
        ),
      ),
    );
  }
}
