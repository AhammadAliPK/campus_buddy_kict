import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus Buddy KICT')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Assalamualaikum!',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Your courses, timetable and profile in one place. '
            'Use the tabs at the bottom to move around.',
          ),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About this app'),
              trailing: const Icon(Icons.chevron_right),
              // a named route: no class name here, MaterialApp builds it
              onTap: () => Navigator.pushNamed(context, '/about'),
            ),
          ),
        ],
      ),
    );
  }
}
