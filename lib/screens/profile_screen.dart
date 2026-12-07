import 'package:flutter/material.dart';

/// Week 3 prerequisite: a profile screen that remembers your nickname.
/// Week 9 adds a double-tap gesture on the avatar that cycles its ring colour.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _editing = false;
  String _nickname = 'Campus Buddy';

  final _nicknameCtrl = TextEditingController();

  int _ringIndex = 0;
  final List<Color> _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    super.dispose();
  }

  void _startEditing() {
    setState(() {
      _nicknameCtrl.text = _nickname;
      _editing = true;
    });
  }

  void _save() {
    final value = _nicknameCtrl.text.trim();
    setState(() {
      if (value.isNotEmpty) {
        _nickname = value;
      }
      _editing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: Icon(_editing ? Icons.check : Icons.edit),
            tooltip: _editing ? 'Save nickname' : 'Edit nickname',
            onPressed: _editing ? _save : _startEditing,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            GestureDetector(
              onDoubleTap: () =>
                  setState(() => _ringIndex = (_ringIndex + 1) % 3),
              child: CircleAvatar(
                radius: 56,
                backgroundColor: _ringColors[_ringIndex],
                child: CircleAvatar(
                  radius: 50,
                  backgroundImage:
                      const NetworkImage('https://picsum.photos/200'),
                  onBackgroundImageError: (_, _) {},
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Double-tap the avatar to change its ring',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            if (_editing)
              TextField(
                controller: _nicknameCtrl,
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  labelText: 'Nickname',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => _save(),
              )
            else
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            const SizedBox(height: 4),
            Text(
              'G251000 · KICT · CSCI 4311',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            const Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.badge_outlined),
                    title: Text('Matric no.'),
                    subtitle: Text('G251000'),
                  ),
                  Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.school_outlined),
                    title: Text('Programme'),
                    subtitle: Text('Bachelor of Computer Science'),
                  ),
                  Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.groups_outlined),
                    title: Text('Section'),
                    subtitle: Text('Section 1'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
