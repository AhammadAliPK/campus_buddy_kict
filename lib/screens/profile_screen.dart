import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nickname = 'Guest Student';
  String _bio = 'Kuliyyah of ICT · Year 4 · Loves nasi ayam and clean code.';
  String _matric = '';

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();

  bool _editing = false;

  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  late final VideoPlayerController _video;
  bool _videoReady = false;

  File? _profilePhoto;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();

    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;

    _loadProfile();

    // Initialize video player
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

  // Load saved profile from SQLite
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

  // Toggle edit mode and save profile
  Future<void> _toggleEdit() async {
    if (_editing) {
      final nickname = _nicknameCtrl.text.trim();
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
        _editing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved successfully')),
      );
    } else {
      setState(() {
        _editing = true;
      });
    }
  }

  // Reset profile
  Future<void> _showResetDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset profile?'),
        content: const Text('This cannot be undone'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _nickname = 'Guest Student';
        _bio = 'Kuliyyah of ICT · Year 4 · Loves nasi ayam and clean code.';
        _matric = '';

        _nicknameCtrl.text = _nickname;
        _bioCtrl.text = _bio;
        _matricCtrl.text = _matric;

        _editing = true;
      });
    }
  }

  // Take profile photo using camera
  Future<void> _takePhoto() async {
    final XFile? photo = await _picker.pickImage(source: ImageSource.camera);

    if (photo == null || !mounted) return;

    setState(() {
      _profilePhoto = File(photo.path);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: Icon(_editing ? Icons.check : Icons.edit),
            tooltip: _editing ? 'Save profile' : 'Edit profile',
            onPressed: _toggleEdit,
          ),

          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Profile photo
            GestureDetector(
              onDoubleTap: () {
                setState(() {
                  _ringIndex = (_ringIndex + 1) % 3;
                });
              },
              child: Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: _ringColors[_ringIndex],
                      backgroundImage: _profilePhoto != null
                          ? FileImage(_profilePhoto!)
                          : null,
                      child: _profilePhoto == null
                          ? const Icon(Icons.camera_alt, size: 35)
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          iconSize: 18,
                          onPressed: _takePhoto,
                          icon: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Editing mode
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

              TextButton.icon(
                onPressed: _showResetDialog,
                icon: const Icon(Icons.refresh),
                label: const Text('Reset'),
              ),
            ] else ...[
              // Display profile details
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 6),

              Text(
                FirebaseAuth.instance.currentUser?.email ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black),
              ),

              const SizedBox(height: 6),

              Text(
                _bio,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),

              const SizedBox(height: 6),

              Text(
                _matric.isEmpty ? 'No matric number' : _matric,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ],

            const SizedBox(height: 12),

            // Video player
            GestureDetector(
              onTap: () {
                setState(() {
                  _video.value.isPlaying ? _video.pause() : _video.play();
                });
              },
              child: _videoReady
                  ? Center(
                      child: SizedBox(
                        width: 700,
                        child: AspectRatio(
                          aspectRatio: _video.value.aspectRatio,
                          child: VideoPlayer(_video),
                        ),
                      ),
                    )
                  : const Text('Loading video...'),
            ),
          ],
        ),
      ),
    );
  }
}
