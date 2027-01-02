import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:video_player/video_player.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _defaultNickname = 'Umairah';
  static const _defaultBio =
      'Kuliyyah of ICT · Year 4 · Love Baking <3.';
  static const _defaultMatric = '2315568';

  String _nickname = _defaultNickname;
  String _bio = _defaultBio;
  String _matric = _defaultMatric;

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  bool _editing = false;

  // Week 9: double-tap the avatar to cycle the ring colour.
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  // Week 10 homework 3: photo from the camera / gallery. Only its file path is
  // kept, in this State, so it's lost on restart: nothing is written to
  // permanent storage, and the picked file sits in the app's temporary cache
  // (Week 11's persistence fixes that).
  String? _photoPath;

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final photo =
          await ImagePicker().pickImage(source: source, maxWidth: 800);
      if (photo == null || !mounted) return; // cancelled
      setState(() => _photoPath = photo.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not get a photo: $e')));
    }
  }

  void _choosePhotoSource() => showModalBottomSheet<void>(
        context: context,
        builder: (sheetContext) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Take a photo'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickPhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from gallery'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickPhoto(ImageSource.gallery);
                },
              ),
              if (_photoPath != null)
                ListTile(
                  leading: const Icon(Icons.restore),
                  title: const Text('Use the default photo'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    setState(() => _photoPath = null);
                  },
                ),
            ],
          ),
        ),
      );

  // Week 10: a controller we own from initState to dispose.
  late final VideoPlayerController _video;
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname; // pre-fill from current state
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;
    _loadProfile(); // Week 11: the saved profile replaces the defaults
    _video = VideoPlayerController.networkUrl(Uri.parse(
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
    ));
    _video.initialize().then((_) {
      if (!mounted) return; // left the screen while it was loading
      setState(() => _videoReady = true);
      _video.play();
    }).catchError((Object _) {}); // offline: keep showing the placeholder
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
    _video.dispose();
    super.dispose();
  }

  /// Week 11: read the saved profile (if any) from SQLite.
  Future<void> _loadProfile() async {
    try {
      final saved = await NotesDb.instance.loadProfile();
      if (saved == null || !mounted) return; // first run: keep the defaults
      setState(() {
        _nickname = saved.nickname;
        _bio = saved.bio;
        _matric = saved.matric;
        _nicknameCtrl.text = _nickname;
        _bioCtrl.text = _bio;
        _matricCtrl.text = _matric;
      });
    } catch (_) {
      // No database here (e.g. widget tests): the defaults stay.
    }
  }

  /// Week 11: write the committed profile to SQLite.
  Future<void> _saveProfile() async {
    try {
      await NotesDb.instance
          .saveProfile(nickname: _nickname, bio: _bio, matric: _matric);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save your profile: $e')));
    }
  }

  void _toggleEdit() {
    final wasEditing = _editing;
    setState(() {
      if (_editing) {
        // leaving edit mode: copy controller values into state
        final nickname = _nicknameCtrl.text.trim();
        // empty or spaces-only nickname falls back to the default
        _nickname = nickname.isEmpty ? _defaultNickname : nickname;
        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim();
        _nicknameCtrl.text = _nickname;
      }
      _editing = !_editing;
    });
    if (wasEditing) _saveProfile(); // leaving edit mode = the Week 3 commit
  }

  void _reset() {
    setState(() {
      _nickname = _defaultNickname;
      _bio = _defaultBio;
      _matric = _defaultMatric;
      _nicknameCtrl.text = _defaultNickname;
      _bioCtrl.text = _defaultBio;
      _matricCtrl.text = _defaultMatric;
    });
    _saveProfile(); // the reset must survive a restart too
  }

  // Week 12 (Step 15): who is signed in. ?. and ?? — no user, empty text.
  // (No Firebase at all, as in widget tests, also means empty text.)
  String get _signedInEmail => Firebase.apps.isEmpty
      ? ''
      : FirebaseAuth.instance.currentUser?.email ?? '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: Icon(_editing ? Icons.check : Icons.edit),
            onPressed: _toggleEdit,
          ),
          // Week 12 (Step 14): one line of auth — the AuthGate's stream
          // flips the app back to sign-in. No Navigator call.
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
            Center(
              child: GestureDetector(
                onDoubleTap: () =>
                    setState(() => _ringIndex = (_ringIndex + 1) % 3),
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: _ringColors[_ringIndex], // the ring
                  child: CircleAvatar(
                    radius: 48,
                    backgroundImage: _photoPath == null
                        ? const AssetImage('assets/me.png')
                        : FileImage(File(_photoPath!)),
                  ),
                ),
              ),
            ),
            Center(
              child: TextButton.icon(
                onPressed: _choosePhotoSource,
                icon: const Icon(Icons.photo_camera_outlined),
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
                onPressed: _reset,
                child: const Text('Reset'),
              ),
            ] else ...[
              Text(_nickname,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center),
              Text(_signedInEmail, textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(_bio,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 6),
              Text(_matric,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ],
            // Week 10: campus video — tap to pause / resume.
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
