import 'dart:io'; // Week 10 HW3: File
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; // Week 10 HW3
import 'package:video_player/video_player.dart'; // Week 10 Step 20
import 'package:campus_buddy_kict/services/notes_db.dart'; // Week 11 Step 24
import 'package:firebase_auth/firebase_auth.dart'; // Week 12 Step 14

const _defaultNickname = 'Guest Student';
const _defaultBio = 'Kuliyyah of ICT · Year 4 · Mobile App Development.';
const _defaultMatric = '2310077';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nickname = 'Zulharizi';
  String _bio = _defaultBio;
  String _matric = _defaultMatric;

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  bool _editing = false;
  // Week 9 Step 5: double-tap the avatar cycles the ring colour
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];
  // Week 10 Step 20: a video controller you own from initState to dispose
  late final VideoPlayerController _video;
  bool _videoReady = false;
  // Week 10 Homework 3: the photo you just took (null = use assets/me.jpg).
  // Why it vanishes after a restart: _photo lives only in this State's
  // memory and the picture sits in a temporary cache folder, so nothing is
  // saved permanently; a restart builds a fresh State with _photo = null.
  File? _photo;

  Future<void> _takePhoto() async {
    final photo = await ImagePicker().pickImage(source: ImageSource.camera);
    if (photo == null) return; // camera closed without a photo
    setState(() => _photo = File(photo.path));
  }

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname; // pre-fill from current state
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;
    _loadProfile(); // Week 11 Step 24
    // Week 10 Step 20
    _video = VideoPlayerController.networkUrl(Uri.parse(
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
    ));
    _video.initialize().then((_) {
      if (!mounted) return;
      setState(() => _videoReady = true);
      _video.play();
    });
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
    _video.dispose(); // Week 10 Step 20
    super.dispose();
  }

  // Week 11 Step 24: the saved profile comes back from the database
  Future<void> _loadProfile() async {
    final row = await NotesDb.instance.loadProfile();
    if (row == null || !mounted) return; // first run: keep the defaults
    setState(() {
      _nickname = row['nickname'] as String;
      _bio = row['bio'] as String;
      _matric = row['matric'] as String;
      _nicknameCtrl.text = _nickname;
      _bioCtrl.text = _bio;
      _matricCtrl.text = _matric;
    });
  }

  void _toggleEdit() {
    setState(() {
      if (_editing) {
        // leaving edit mode: copy controller values into state
        final nickname = _nicknameCtrl.text.trim();
        // Homework 2: empty or spaces-only nickname falls back to the default
        _nickname = nickname.isEmpty ? _defaultNickname : nickname;
        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim();
        // keep the boxes in sync with what was actually saved
        _nicknameCtrl.text = _nickname;
        // Week 11 Step 24: the save commits -> write it to the database
        NotesDb.instance.saveProfile(_nickname, _bio, _matric);
      }
      _editing = !_editing;
    });
  }

  // Section D exercise: put everything back to the original values
  void _reset() {
    setState(() {
      _nickname = _defaultNickname;
      _bio = _defaultBio;
      _matric = _defaultMatric;
      _nicknameCtrl.text = _nickname;
      _bioCtrl.text = _bio;
      _matricCtrl.text = _matric;
    });
    NotesDb.instance.saveProfile(_nickname, _bio, _matric); // Week 11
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
          // Week 12 Step 14: sign out. The AuthGate stream flips back.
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
            // Homework 3: own photo from assets/ instead of the internet
            // Week 9 Step 5: GestureDetector is the OUTERMOST widget.
            // The outer avatar is the coloured ring (not const: its colour
            // changes at runtime); the inner one is still your photo.
            GestureDetector(
              onDoubleTap: () =>
                  setState(() => _ringIndex = (_ringIndex + 1) % 3),
              child: CircleAvatar(
                radius: 52,
                backgroundColor: _ringColors[_ringIndex], // the ring
                child: CircleAvatar(
                  radius: 48,
                  // Week 10 HW3: camera photo if you took one
                  backgroundImage: _photo != null
                      ? FileImage(_photo!)
                      : const AssetImage('assets/me.jpg'),
                ),
              ),
            ),
            // Week 10 Homework 3: take a real profile photo
            Center(
              child: TextButton.icon(
                onPressed: _takePhoto,
                icon: const Icon(Icons.photo_camera),
                label: const Text('Take photo'),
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
              // Homework 1: matric number box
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
              TextButton(onPressed: _reset, child: const Text('Reset')),
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              // Week 12 Step 15: who is signed in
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
                _matric,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
            // Week 10 Step 20: the campus video, tap to pause / resume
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
