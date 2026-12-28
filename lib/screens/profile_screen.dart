import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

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
  String _matric = '202300000';
  final _matricCtrl = TextEditingController();
  String _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  bool _editing = false;
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];
  late final VideoPlayerController _video;
  bool _videoReady = false;
  File? _profilePhoto;
  final ImagePicker _picker = ImagePicker();

  Future<void> _loadProfile() async {
    final profile = await NotesDb.instance.loadProfile();

    if (profile == null || !mounted) return;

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
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname; // pre-fill from current state
    _matricCtrl.text = _matric;
    _bioCtrl.text = _bio;
    _loadProfile();
    _video = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      ),
    );
    _video.initialize().then((_) {
      setState(() => _videoReady = true);
      _video.play();
    });
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _matricCtrl.dispose();
    _bioCtrl.dispose();
    _video.dispose();
    super.dispose();
  }

  Future<void> _toggleEdit() async {
    final saving = _editing;

    setState(() {
      if (_editing) {
        _nickname = _nicknameCtrl.text.trim().isEmpty
            ? 'Guest Student'
            : _nicknameCtrl.text.trim();

        _nicknameCtrl.text = _nickname;
        _matric = _matricCtrl.text.trim();
        _bio = _bioCtrl.text.trim();
      }

      _editing = !_editing;
    });

    if (saving) {
      await NotesDb.instance.saveProfile(_nickname, _bio, _matric);
    }
  }

  Future<void> _takePhoto() async {
    final photo = await _picker.pickImage(source: ImageSource.camera);

    if (photo == null || !mounted) return;

    setState(() {
      _profilePhoto = File(photo.path);
    });
  }

  void _resetProfile() {
    setState(() {
      _nickname = 'Guest Student';
      _matric = '202300000';
      _matricCtrl.text = _matric;
      _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';

      // Reset the text inside the input fields
      _nicknameCtrl.text = _nickname;
      _bioCtrl.text = _bio;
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
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // const CircleAvatar(
            //   radius: 48,
            //   backgroundImage: AssetImage('assets/me.jpg'),
            // ),
            GestureDetector(
              onDoubleTap: () =>
                  setState(() => _ringIndex = (_ringIndex + 1) % 3),
              child: CircleAvatar(
                radius: 52,
                backgroundColor: _ringColors[_ringIndex], // the ring
                child: CircleAvatar(
                  radius: 48,
                  backgroundImage: _profilePhoto != null
                      ? FileImage(_profilePhoto!)
                      : const AssetImage('assets/me.jpg'),
                ),
              ),
            ),
            // Assignment 8 — Camera stretch
            IconButton(
              tooltip: 'Take profile photo',
              icon: const Icon(Icons.camera_alt),
              onPressed: _takePhoto,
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
              const SizedBox(height: 12),
              TextButton(onPressed: _resetProfile, child: const Text('Reset')),
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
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

            // Step 20 — ADD START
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
            // ADD END
          ],
        ),
      ),
    );
  }
}
