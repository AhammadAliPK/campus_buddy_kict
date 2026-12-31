import 'dart:io'; // ← NEW (HW 8.3): File

import 'package:firebase_auth/firebase_auth.dart'; // <- ADD (Week 12 Step 14)
import 'package:flutter/foundation.dart'; // ← NEW (HW 8.3): kIsWeb
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; // ← NEW (HW 8.3)
import 'package:video_player/video_player.dart'; // <- ADD (Week 10 Step 20)
import 'package:campus_buddy_kict/services/notes_db.dart'; // ← NEW (Week 11)

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nickname = 'Guest Student';
  String _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  String _matric = ''; // ← NEW (Week 11 Step 24): the table has a matric column
  final _matricCtrl = TextEditingController(); // ← NEW
  bool _editing = false;
  int _ringIndex = 0; // ← NEW (Week 9 Step 5)
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple]; // ← NEW
  late final VideoPlayerController _video; // <- ADD (Week 10 Step 20)
  bool _videoReady = false; // <- ADD
  bool _videoFailed = false; // <- ADD (not in the lab): no internet etc.

  // ← NEW (homework 8.3): the photo you just took (null = assets/me.jpg).
  // Why it vanishes after a restart: _photo only lives in this State's
  // memory — a restart builds a fresh State with _photo = null, and nothing
  // saved the photo's path to permanent storage (the file itself also sits
  // in the app's temporary cache folder, which Android may clear).
  final _picker = ImagePicker();
  XFile? _photo;

  Future<void> _takePhoto() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 600, // an avatar doesn't need a 12-megapixel file
      );
      if (photo == null || !mounted) return; // cancelled the camera
      setState(() => _photo = photo);
    } catch (e) {
      // e.g. no camera, or camera permission refused
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not take a photo: $e')));
    }
  }

  ImageProvider get _avatarImage {
    final photo = _photo;
    if (photo == null) return const AssetImage('assets/me.jpg');
    // FileImage(File(path)) as in the homework. On web there are no
    // files — the path is a blob: URL — so load it like a web image.
    return kIsWeb ? NetworkImage(photo.path) : FileImage(File(photo.path));
  }

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;
    // pre-fill from current state
    _loadProfile(); // ← NEW (Week 11 Step 24)

    // <- ADD (Week 10 Step 20). Note: the Profile tab lives in the shell's
    // IndexedStack, which builds every tab at app start — so this starts
    // playing while you are still on Home. The clip is short; if it has
    // finished when you open Profile, tap it and it starts again.
    _video = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      ),
    );
    _video
        .initialize()
        .then((_) {
          if (!mounted) return; // screen closed while loading
          setState(() => _videoReady = true);
          _video.play();
        })
        .catchError((Object e) {
          // not in the lab: offline, or a platform without video_player
          // (Windows desktop) -> show a message instead of crashing
          debugPrint('ProfileScreen: video failed — $e');
          if (mounted) setState(() => _videoFailed = true);
        });
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose(); // ← NEW
    _video.dispose(); // <- ADD (Week 10 Step 20)
    super.dispose();
  }

  // ← NEW (Week 11 Step 24): the saved profile replaces the defaults
  Future<void> _loadProfile() async {
    try {
      final saved = await NotesDb.instance.loadProfile();
      if (saved == null || !mounted) return; // first run: keep defaults
      setState(() {
        _nickname = saved.nickname;
        _bio = saved.bio;
        _matric = saved.matric;
      });
      _nicknameCtrl.text = _nickname;
      _bioCtrl.text = _bio;
      _matricCtrl.text = _matric;
    } catch (e) {
      debugPrint('ProfileScreen: could not load the profile — $e');
    }
  }

  void _toggleEdit() {
    setState(() {
      if (_editing) {
        // leaving edit mode: copy controller values into state
        _nickname = _nicknameCtrl.text.trim();
        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim(); // ← NEW
        _saveProfile(); // ← NEW (Week 11 Step 24): ...and into the DB
      }
      _editing = !_editing; // ← CHANGED: moved inside setState
    });
  }

  // ← NEW (Week 11 Step 24)
  Future<void> _saveProfile() async {
    try {
      await NotesDb.instance.saveProfile(
        nickname: _nickname,
        bio: _bio,
        matric: _matric,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Profile not saved: $e')));
    }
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
          IconButton(
            // <- ADD (Week 12 Step 14): the AuthGate does the rest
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
            // ← CHANGED (Week 9 Step 5): double-tap cycles the ring colour
            GestureDetector(
              onDoubleTap: () =>
                  setState(() => _ringIndex = (_ringIndex + 1) % 3),
              child: Center(
                // Center: the Column stretches its children, so without it
                // the whole row (not just the circle) would catch taps
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: _ringColors[_ringIndex], // the ring
                  child: CircleAvatar(
                    radius: 48,
                    backgroundImage: _avatarImage, // ← CHANGED (HW 8.3)
                  ),
                ),
              ),
            ),
            Center(
              // ← NEW (homework 8.3)
              child: TextButton.icon(
                onPressed: _takePhoto,
                icon: const Icon(Icons.photo_camera),
                label: Text(_photo == null ? 'Take profile photo' : 'Retake'),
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
                // ← NEW (Week 11 Step 24)
                controller: _matricCtrl,
                decoration: const InputDecoration(
                  labelText: 'Matric no.',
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
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              Text(
                // <- ADD (Week 12 Step 15): the signed-in account
                FirebaseAuth.instance.currentUser?.email ?? '',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                _bio,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              if (_matric.isNotEmpty) // ← NEW (Week 11 Step 24)
                Text(
                  'Matric: $_matric',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54),
                ),
            ],
            const SizedBox(height: 12), // <- ADD (Week 10 Step 20)
            GestureDetector(
              // <- ADD: tap to pause / resume
              onTap: () => setState(() {
                _video.value.isPlaying ? _video.pause() : _video.play();
              }),
              child: _videoReady
                  ? AspectRatio(
                      aspectRatio: _video.value.aspectRatio,
                      child: VideoPlayer(_video),
                    )
                  : Text(
                      _videoFailed
                          ? 'Video unavailable — check your internet'
                          : 'Loading video...',
                      textAlign: TextAlign.center,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
