import 'package:flutter/material.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Week 9: Avatar ring colours
  int _ringIndex = 0;

  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),

            // Week 9: Double-tap to change ring colour
            GestureDetector(
              onDoubleTap: () {
                setState(() {
                  _ringIndex = (_ringIndex + 1) % _ringColors.length;
                });
              },
              child: CircleAvatar(
                radius: 55,
                backgroundColor: _ringColors[_ringIndex],
                child: const CircleAvatar(
                  radius: 48,
                  backgroundColor: Colors.indigo,
                  child: Icon(Icons.person, size: 65, color: Colors.white),
                ),
              ),
            ),

            const SizedBox(height: 8),
            const Text(
              'Double-tap avatar to change ring colour',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),

            const SizedBox(height: 16),
            const Text(
              'Student Name',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'KICT Student',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 30),
            const Divider(),
            const ProfileInfoRow(
              icon: Icons.badge_outlined,
              label: 'Matric Number',
              value: 'Your matric number',
            ),
            const ProfileInfoRow(
              icon: Icons.school_outlined,
              label: 'Faculty',
              value:
                  'Kulliyyah of Information and '
                  'Communication Technology',
            ),
            const ProfileInfoRow(
              icon: Icons.menu_book_outlined,
              label: 'Programme',
              value: 'Your programme',
            ),
            const ProfileInfoRow(
              icon: Icons.email_outlined,
              label: 'Email',
              value: 'your.email@example.com',
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileInfoRow extends StatelessWidget {
  const ProfileInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 6),
      leading: Icon(icon, color: Colors.indigo),
      title: Text(
        label,
        style: const TextStyle(fontSize: 13, color: Colors.grey),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(fontSize: 16, color: Colors.black87),
      ),
    );
  }
}
