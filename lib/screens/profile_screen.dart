import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Week 12

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nickname = 'Guest Student';
  String _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
  String _matric = '';

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();

  bool _editing = false;
  bool _profileLoading = true;

  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  // Week 10: Video player
  late final VideoPlayerController _video;
  bool _videoReady = false;

  // Week 10 Homework 3: Camera
  final _picker = ImagePicker();
  File? _photo;

  @override
  void initState() {
    super.initState();

    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;

    // Week 11: Load saved profile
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

  // Week 11 Step 24: Load profile from SQLite
  Future<void> _loadProfile() async {
    final profile = await NotesDb.instance.loadProfile();

    if (!mounted) return;

    setState(() {
      if (profile != null) {
        _nickname = profile['nickname'] as String;
        _bio = profile['bio'] as String;
        _matric = profile['matric'] as String;

        _nicknameCtrl.text = _nickname;
        _bioCtrl.text = _bio;
        _matricCtrl.text = _matric;
      }

      _profileLoading = false;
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

  // Week 10 Homework 3: Take profile photo
  Future<void> _takePhoto() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
      );

      if (photo == null || !mounted) return;

      setState(() {
        _photo = File(photo.path);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open camera'),
        ),
      );
    }
  }

  // Week 11 Step 24: Save profile to SQLite
  Future<void> _toggleEdit() async {
    if (_editing) {
      final nickname = _nicknameCtrl.text.trim();
      final bio = _bioCtrl.text.trim();
      final matric = _matricCtrl.text.trim();

      await NotesDb.instance.saveProfile(
        nickname,
        bio,
        matric,
      );

      if (!mounted) return;

      setState(() {
        _nickname = nickname;
        _bio = bio;
        _matric = matric;
        _editing = false;
      });
    } else {
      setState(() {
        _editing = true;
      });
    }
  }

  void _resetText() {
    setState(() {
      _nicknameCtrl.text = 'Guest Student';
      _bioCtrl.text =
      'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
      _matricCtrl.text = '';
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
            onPressed: _profileLoading ? null : _toggleEdit,
          ),

          // Week 12 Step 14: Sign-out button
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
            // Week 9 Step 5: Double-tap to change ring colour
            GestureDetector(
              onDoubleTap: () =>
                  setState(() => _ringIndex = (_ringIndex + 1) % 3),
              child: CircleAvatar(
                radius: 52,
                backgroundColor: _ringColors[_ringIndex],
                child: CircleAvatar(
                  radius: 48,
                  backgroundImage: _photo != null
                      ? FileImage(_photo!)
                      : const NetworkImage(
                    'https://picsum.photos/200',
                  ),
                ),
              ),
            ),

            // Week 10 Homework 3: Camera button
            const SizedBox(height: 8),
            Center(
              child: IconButton(
                icon: const Icon(Icons.camera_alt),
                tooltip: 'Take profile photo',
                onPressed: _takePhoto,
              ),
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

              // Week 11: Matric number field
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

              ElevatedButton.icon(
                onPressed: _toggleEdit,
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),

              TextButton(
                onPressed: _resetText,
                child: const Text('Reset'),
              ),
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),


              const SizedBox(height: 6),
              Text(
                FirebaseAuth.instance.currentUser?.email ?? '',
                textAlign: TextAlign.center,
              ),


              if (_matric.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Matric No: $_matric',
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: 6),

              Text(
                _bio,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ],


            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => setState(() {
                _video.value.isPlaying
                    ? _video.pause()
                    : _video.play();
              }),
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