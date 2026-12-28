import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  String _nickname = 'Guest Student';
  String _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
  String _matric = '202300000';

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();

  bool _editing = false;

  late final VideoPlayerController _video;
  bool _videoReady = false;

  final ImagePicker _picker = ImagePicker();
  String? _photoPath;

  @override
  void initState() {
    super.initState();

    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;

    _loadProfile();

    _video = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      ),
    );

    _video.initialize().then((_) {
      if (!mounted) return;
      setState(() => _videoReady = true);
      _video.play();
    });
  }

  Future<void> _loadProfile() async {
    final profile = await NotesDb.instance.getProfile();

    if (!mounted || profile == null) return;

    setState(() {
      _nickname = profile['nickname'] as String;
      _bio = profile['bio'] as String;
      _matric = profile['matric'] as String;

      _nicknameCtrl.text = _nickname;
      _bioCtrl.text = _bio;
      _matricCtrl.text = _matric;
    });
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
    _video.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    final photo = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 800,
    );

    if (photo != null && mounted) {
      setState(() {
        _photoPath = photo.path;
      });
    }
  }

  Future<void> _toggleEdit() async {
    if (_editing) {
      final nickname = _nicknameCtrl.text.trim().isEmpty
          ? 'Guest Student'
          : _nicknameCtrl.text.trim();

      final bio = _bioCtrl.text.trim();
      final matric = _matricCtrl.text.trim();

      await NotesDb.instance.saveProfile(
        nickname: nickname,
        bio: bio,
        matric: matric,
      );

      if (!mounted) return;

      setState(() {
        _nickname = nickname;
        _bio = bio;
        _matric = matric;

        _nicknameCtrl.text = _nickname;
        _bioCtrl.text = _bio;
        _matricCtrl.text = _matric;

        _editing = false;
      });
    } else {
      setState(() {
        _editing = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider profileImage = _photoPath != null
        ? FileImage(File(_photoPath!))
        : const AssetImage('assets/me.jpg');

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: Icon(_editing ? Icons.check : Icons.edit),
            onPressed: _toggleEdit,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onDoubleTap: () {
                setState(() => _ringIndex = (_ringIndex + 1) % 3);
              },
              child: CircleAvatar(
                radius: 52,
                backgroundColor: _ringColors[_ringIndex],
                child: CircleAvatar(radius: 48, backgroundImage: profileImage),
              ),
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: _takePhoto,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Take Profile Photo'),
            ),

            const SizedBox(height: 12),

            if (_editing) ...[
              TextField(
                controller: _nicknameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nickname',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: _bioCtrl,
                maxLines: 3,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  labelText: 'Bio',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: _matricCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Matric Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge),
                ),
              ),

              const SizedBox(height: 12),

              ElevatedButton.icon(
                onPressed: _toggleEdit,
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),

              TextButton(
                onPressed: () {
                  setState(() {
                    _nickname = 'Guest Student';
                    _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
                    _matric = '202300000';

                    _nicknameCtrl.text = _nickname;
                    _bioCtrl.text = _bio;
                    _matricCtrl.text = _matric;
                  });
                },
                child: const Text('Reset'),
              ),
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),

              Text(
                FirebaseAuth.instance.currentUser?.email ?? '',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 6),

              Text(
                _bio,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),

              const SizedBox(height: 6),

              Text(
                'Matric No: $_matric',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],

            const SizedBox(height: 12),

            GestureDetector(
              onTap: () {
                setState(() {
                  _video.value.isPlaying ? _video.pause() : _video.play();
                });
              },
              child: _videoReady
                  ? AspectRatio(
                      aspectRatio: _video.value.aspectRatio,
                      child: VideoPlayer(_video),
                    )
                  : const Text('Loading video...'),
            ),
          ],
        ),
      ),
    );
  }
}
