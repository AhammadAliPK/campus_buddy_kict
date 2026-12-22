import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:campus_buddy_kict/services/auth_service.dart'; // Week 12 Step 14

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nickname = 'Guest Student';
  String _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
  String _matric = '2317783';
  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  bool _editing = false;
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];
  late final VideoPlayerController _video;
  bool _videoReady = false;
  XFile? _photo; // Homework 3 (camera stretch): temp file only.
  final _picker = ImagePicker();
  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname; // pre-fill from current state
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;
    _video = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      ),
    );
    // Test-safe: no native video plugin in widget tests / offline — the
    // placeholder text stays instead of crashing initState.
    _video
        .initialize()
        .then((_) {
          if (!mounted) return;
          setState(() => _videoReady = true);
          _video.play().catchError((Object _) {});
        })
        .catchError((Object _) {});
    _loadProfile(); // Week 11 Step 24: restore nickname/bio/matric
  }

  /// Week 11 Step 24: load the saved profile row (id = 1) from SQLite.
  /// No row yet (first run) or no DB plugin (widget tests) -> keep the
  /// built-in defaults above.
  Future<void> _loadProfile() async {
    try {
      final row = await NotesDb.instance.loadProfile();
      if (row == null || !mounted) return;
      setState(() {
        _nickname = row['nickname'] ?? _nickname;
        _bio = row['bio'] ?? _bio;
        _matric = row['matric'] ?? _matric;
        _nicknameCtrl.text = _nickname;
        _bioCtrl.text = _bio;
        _matricCtrl.text = _matric;
      });
    } catch (_) {
      // Offline/test fallback: defaults stay on screen.
    }
  }

  /// Week 11 Step 24: write the just-saved values to the profile table.
  Future<void> _saveProfile() async {
    try {
      await NotesDb.instance.saveProfile(
        nickname: _nickname,
        bio: _bio,
        matric: _matric,
      );
    } catch (_) {
      // Persistence is best-effort here; the UI state already updated.
    }
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
    _video.dispose();
    super.dispose();
  }

  /// Homework 3: take a real profile photo with the camera.
  /// NOTE: the photo still vanishes after restart (temp file only);
  /// Week 11 Step 24 persists the text profile (nickname/bio/matric)
  /// to SQLite — see _loadProfile/_saveProfile.
  Future<void> _takePhoto() async {
    final photo = await _picker.pickImage(source: ImageSource.camera);
    if (photo == null) return;
    setState(() => _photo = photo);
  }

  void _toggleEdit() {
    final saving = _editing;
    setState(() {
      if (_editing) {
        // leaving edit mode: copy controller values into state
        final nickname = _nicknameCtrl.text.trim();
        _nickname = nickname.isEmpty ? 'Guest Student' : nickname;
        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim();
      }
      _editing = !_editing;
    });
    // Week 11 Step 24: wherever the Week 3 save commits, write the DB too.
    if (saving) _saveProfile();
  }

  void _resetProfile() {
    setState(() {
      _nickname = 'Guest Student';
      _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
      _matric = '2317783';
      _nicknameCtrl.text = _nickname;
      _bioCtrl.text = _bio;
      _matricCtrl.text = _matric;
    });
    _saveProfile(); // reset survives restart as well
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: Icon(_editing ? Icons.check : Icons.edit),
            onPressed: _toggleEdit,
          ),
          // Week 12 Step 14: sign out. In real mode this is
          // FirebaseAuth.instance.signOut(); still no Navigator
          // calls — the AuthGate stream flips back to sign-in.
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () => AuthService.signOut(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  GestureDetector(
                    onDoubleTap: () =>
                        setState(() => _ringIndex = (_ringIndex + 1) % 3),
                    child: CircleAvatar(
                      radius: 52,
                      backgroundColor: _ringColors[_ringIndex], // the ring
                      child: CircleAvatar(
                        radius: 48,
                        backgroundImage: _photo == null
                            ? const AssetImage('assets/images/profile.jpg')
                            : FileImage(File(_photo!.path)) as ImageProvider,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: IconButton.filledTonal(
                      icon: const Icon(Icons.camera_alt, size: 20),
                      tooltip: 'Take profile photo',
                      onPressed: _takePhoto,
                    ),
                  ),
                ],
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
                  labelText: 'Matric number',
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
              TextButton(onPressed: _resetProfile, child: const Text('Reset')),
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              // Week 12 Step 15: who's signed in.
              // (= Text(FirebaseAuth.instance.currentUser?.email ?? '')
              // in real mode; AuthService.currentEmail wraps that.)
              Text(
                AuthService.currentEmail ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54, fontSize: 13),
              ),
              const SizedBox(height: 6),
              Text(
                _bio,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 4),
              Text(
                _matric,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black38, fontSize: 12),
              ),
            ],
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => setState(() {
                _video.value.isPlaying ? _video.pause() : _video.play();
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
