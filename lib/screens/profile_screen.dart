import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';   // ← NEW: Week 10 video
import 'package:campus_buddy_kict/services/notes_db.dart';   // ← NEW: Week 11

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nickname = 'MUHAMMAD HARITH IKHWAN';
  String _bio = 'Kuliyyah of ICT · Year 4 · Data Science/AI';
  String _matric = '2310515';   // ← NEW: HW1
  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();   // ← NEW: HW1
  bool _editing = false;
  int _ringIndex = 0;
  File? _photo;                                   // ← NEW: Week 10 HW3
  late final VideoPlayerController _video;
  bool _videoReady = false;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];
  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;   // ← NEW
    // pre-fill from current state
    _loadProfile();   // ← NEW: Week 11
    _video = VideoPlayerController.networkUrl(Uri.parse(
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
    ));
    _video.initialize().then((_) {
      if (!mounted) return;   // ← NEW: signed out before the video loaded
      setState(() => _videoReady = true);
      _video.play();
    });
  }
  Future<void> _loadProfile() async {                        // ← NEW: Week 11
    final row = await NotesDb.instance.loadProfile();
    if (row == null || !mounted) return;   // nothing saved yet: keep the defaults
    setState(() {
      _nickname = row['nickname'] as String;
      _bio = row['bio'] as String;
      _matric = row['matric'] as String;
      _nicknameCtrl.text = _nickname;
      _bioCtrl.text = _bio;
      _matricCtrl.text = _matric;
    });
  }
  Future<void> _takePhoto() async {
    final photo = await ImagePicker().pickImage(source: ImageSource.camera);
    if (photo == null) return;   // user cancelled
    setState(() => _photo = File(photo.path));
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
    _video.dispose();   // ← NEW
    super.dispose();
  }

    void _toggleEdit() {
    setState(() {
      if (_editing) {
        // leaving edit mode: copy controller values into state
        final name = _nicknameCtrl.text.trim();
        _nickname = name.isEmpty ? 'Guest Student' : name;   // ← NEW: HW2 empty → Guest Student
        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim();                   // ← NEW: HW1
      }
      _editing = !_editing;                                  // ← MOVED: now inside setState
    });
    if (!_editing) {                                         // ← NEW: Week 11 save to the database
      NotesDb.instance.saveProfile(_nickname, _bio, _matric);
    }
  }

  void _reset() {                                            // ← NEW: Exercise
    setState(() {
      _nickname = 'Guest Student';
      _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
      _matric = '2310515';
      _nicknameCtrl.text = _nickname;   // fix the boxes too
      _bioCtrl.text = _bio;
      _matricCtrl.text = _matric;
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
          IconButton(                                        // ← NEW: Week 12 sign out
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
            GestureDetector(                                   // ← NEW: Week 9 double-tap
              onDoubleTap: () =>
                  setState(() => _ringIndex = (_ringIndex + 1) % 3),
              child: CircleAvatar(
                radius: 52,
                backgroundColor: _ringColors[_ringIndex],
                child: CircleAvatar(
                  radius: 48,
                  backgroundImage: _photo != null
                      ? FileImage(_photo!)
                      : const AssetImage('assets/me.jpg') as ImageProvider,
                ),
              ),
            ),
            TextButton.icon(                               // ← NEW: Week 10 HW3
              onPressed: _takePhoto,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Take photo'),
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
              TextField(                                     // ← NEW: HW1
                controller: _matricCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Matric number',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _toggleEdit,
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),
              TextButton(                                    // ← NEW: Exercise
                onPressed: _reset,
                child: const Text('Reset'),
              ),
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              Text(                                          // ← NEW: Week 12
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
              Text(                                          // ← NEW: HW1 small grey text
                'Matric: $_matric',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
            const SizedBox(height: 12),                  // ← NEW: Week 10 video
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
