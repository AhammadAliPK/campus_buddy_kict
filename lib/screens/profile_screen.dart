import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nickname = 'Guest Student';
  String _bio = 'Kuliyyah of ICT Year 2. Loves nasi ayam and clean code.';
  String _matric = 'G251000';

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  bool _editing = false;
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  final ImagePicker _picker = ImagePicker();
  File? _pickedPhoto;

  late final VideoPlayerController _video;
  bool _videoReady = false;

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
    final saved = await NotesDb.instance.getProfile();
    if (saved == null || !mounted) return;
    setState(() {
      _nickname = saved.nickname;
      _bio = saved.bio;
      _matric = saved.matric;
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
    final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
    if (photo == null || !mounted) return;
    setState(() => _pickedPhoto = File(photo.path));
  }

  Future<void> _toggleEdit() async {
    if (_editing) {
      final enteredNickname = _nicknameCtrl.text.trim();
      final nextNickname =
          enteredNickname.isEmpty ? 'Guest Student' : enteredNickname;
      final nextBio = _bioCtrl.text.trim();
      final nextMatric = _matricCtrl.text.trim();

      setState(() {
        _nickname = nextNickname;
        _nicknameCtrl.text = nextNickname;
        _bio = nextBio;
        _matric = nextMatric;
        _editing = false;
      });

      await NotesDb.instance.saveProfile(
        ProfileRecord(
          nickname: nextNickname,
          bio: nextBio,
          matric: nextMatric,
        ),
      );
      return;
    }

    setState(() => _editing = true);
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
            Center(
              child: GestureDetector(
                onDoubleTap: () =>
                    setState(() => _ringIndex = (_ringIndex + 1) % 3),
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: _ringColors[_ringIndex],
                  child: ClipOval(
                    child: SizedBox(
                      width: 96,
                      height: 96,
                      child: _pickedPhoto != null
                          ? Image.file(_pickedPhoto!, fit: BoxFit.cover)
                          : Image.asset('assets/me.jpeg', fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: _takePhoto,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Take photo'),
              ),
            ),
            const SizedBox(height: 4),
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
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () async {
                  const defaultNickname = 'Guest Student';
                  const defaultBio =
                      'Kuliyyah of ICT Year 2. Loves nasi ayam and clean code.';
                  const defaultMatric = 'G251000';

                  setState(() {
                    _nickname = defaultNickname;
                    _bio = defaultBio;
                    _matric = defaultMatric;
                    _pickedPhoto = null;

                    _nicknameCtrl.text = _nickname;
                    _bioCtrl.text = _bio;
                    _matricCtrl.text = _matric;
                  });

                  await NotesDb.instance.saveProfile(
                    ProfileRecord(
                      nickname: defaultNickname,
                      bio: defaultBio,
                      matric: defaultMatric,
                    ),
                  );
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Reset to Default'),
              ),
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Matric: $_matric',
                style: const TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _bio,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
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