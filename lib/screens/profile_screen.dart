import 'package:flutter/material.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _ringIndex = 0;
  final List<Color> _ringColors = const [
    Colors.teal,
    Colors.amber,
    Colors.purple,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onDoubleTap: () => setState(
                () => _ringIndex = (_ringIndex + 1) % _ringColors.length,
              ),
              child: CircleAvatar(
                radius: 52,
                backgroundColor: _ringColors[_ringIndex],
                child: const CircleAvatar(
                  radius: 48,
                  backgroundImage: NetworkImage('https://picsum.photos/200'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text('Double-tap avatar to change ring colour'),
          ],
        ),
      ),
    );
  }
}
