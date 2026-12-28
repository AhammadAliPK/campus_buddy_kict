import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart'; // Week 12
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart'; // Week 10 Step 20
import 'package:campus_buddy_kict/services/notes_db.dart'; // Week 11

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nickname = 'Guest Student';
  String _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
  String _matric = '2311252';
  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  bool _editing = false;
  // Week 9 Step 5 — double-tap the avatar to cycle its ring colour
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];
  // Assignment 8 HW3 — why the photo vanishes after a restart: _photo is
  // only a field of this State object in RAM, and nothing writes it to
  // storage, so when the app closes the State (and the photo) is gone.
  // Week 10 — the photo picked from the camera or gallery. Not saved yet:
  // it is gone after a restart (the Week 11 profile table is text only).
  File? _photo;
  // Week 10 Step 20 — a controller we own from initState to dispose
  late final VideoPlayerController _video;
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname; // pre-fill from current state
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;
    _loadProfile(); // Week 11 — then swap in the saved one, if there is one
    _video = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      ),
    );
    _video.initialize().then((_) {
      if (!mounted) return; // left the screen before it loaded
      setState(() => _videoReady = true);
      _video.play();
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

  /// Week 11 Step 24 — read the saved profile. No row yet = keep the defaults.
  Future<void> _loadProfile() async {
    final row = await NotesDb.instance.loadProfile();
    if (row == null || !mounted) return;
    setState(() {
      _nickname = row['nickname'] as String;
      _bio = row['bio'] as String;
      _matric = row['matric'] as String;
      _nicknameCtrl.text = _nickname;
      _bioCtrl.text = _bio;
      _matricCtrl.text = _matric;
    });
  }

  /// Week 10 — plugin -> permission prompt (first time) -> async result
  /// -> feed a widget. null means the user backed out without picking.
  Future<void> _pickPhoto(ImageSource source) async {
    final photo = await ImagePicker().pickImage(
      source: source,
      maxWidth: 800, // no need for a 12 MP avatar
    );
    if (photo == null) return;
    setState(() => _photo = File(photo.path));
  }

  // Same bottom-sheet pattern as the Week 9 long-press menu.
  void _choosePhotoSource() => showModalBottomSheet(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Choose from gallery'),
            onTap: () {
              Navigator.pop(context);
              _pickPhoto(ImageSource.gallery);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera),
            title: const Text('Take a photo'),
            onTap: () {
              Navigator.pop(context);
              _pickPhoto(ImageSource.camera);
            },
          ),
          if (_photo != null)
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove photo'),
              onTap: () {
                Navigator.pop(context);
                setState(() => _photo = null);
              },
            ),
        ],
      ),
    ),
  );

  void _toggleEdit() {
    setState(() {
      if (_editing) {
        final nick = _nicknameCtrl.text.trim();
        _nickname = nick.isEmpty ? 'Guest Student' : nick; // Homework 2
        _nicknameCtrl.text = _nickname; // so the box shows it next time
        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim(); // Homework 1
        // Week 11 — the save commits here, so write it to the DB here too
        NotesDb.instance.saveProfile(
          nickname: _nickname,
          bio: _bio,
          matric: _matric,
        );
      }
      _editing = !_editing;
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
            onPressed: _toggleEdit,
          ),
          // Week 12 — no Navigator here: the AuthGate flips to sign-in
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
            /*const CircleAvatar(
              radius: 48,
              backgroundImage: AssetImage('assets/me.jpg'),
            ),*/
            // No outer const any more: the ring colour changes at runtime.
            Center(
              child: GestureDetector(
                onDoubleTap: () =>
                    setState(() => _ringIndex = (_ringIndex + 1) % 3),
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: _ringColors[_ringIndex], // the ring
                  // Week 10 — the picked photo, or my asset photo
                  child: CircleAvatar(
                    radius: 48,
                    backgroundImage: _photo != null
                        ? FileImage(_photo!)
                        : const AssetImage('assets/me.jpg'),
                  ),
                ),
              ),
            ),
            if (_editing)
              Center(
                child: TextButton.icon(
                  onPressed: _choosePhotoSource,
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Change photo'),
                ),
              ),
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
              TextButton(
                onPressed: () {
                  setState(() {
                    _nickname = 'Guest Student';
                    _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
                    _nicknameCtrl.text = _nickname;
                    _bioCtrl.text = _bio;
                    _matricCtrl.text = _matric;
                  });
                },
                child: const Text('Reset'),
              ),
              const SizedBox(height: 12),
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              // Week 12 — who is signed in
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
              const SizedBox(height: 4),
              Text(
                _matric,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
            // Week 10 Step 20 — campus video, tap to pause / resume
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
                  : const Text('Loading video...', textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}
