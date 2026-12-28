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
  static const _defaultNickname = 'Guest Student';
  static const _defaultBio =
      'Kuliyyah of ICT Year 4\nLoves Chelsea and coffee.';
  static const _defaultMatric = '202300000'; // Replace with your matric number

  String _nickname = 'Irfan';
  String _bio = _defaultBio;
  String _matric = _defaultMatric;

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  final _picker = ImagePicker();

  File? _pickedPhoto;
  bool _editing = false;
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  late final VideoPlayerController _video;
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;
    _loadProfileFromDb();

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

  Future<void> _loadProfileFromDb() async {
    final saved = await NotesDb.instance.loadProfile();
    if (saved == null || !mounted) return;
    setState(() {
      _nickname = saved['nickname']!;
      _bio = saved['bio']!;
      _matric = saved['matric']!;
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
    final photo = await _picker.pickImage(source: ImageSource.camera);
    if (photo == null || !mounted) return;
    setState(() => _pickedPhoto = File(photo.path));
  }

  Future<void> _toggleEdit() async {
    if (_editing) {
      final trimmedName = _nicknameCtrl.text.trim();
      final nextNickname =
          trimmedName.isEmpty ? _defaultNickname : trimmedName;
      final nextBio = _bioCtrl.text.trim();
      final nextMatric = _matricCtrl.text.trim();

      await NotesDb.instance.saveProfile(
        nickname: nextNickname,
        bio: nextBio,
        matric: nextMatric,
      );

      if (!mounted) return;
      setState(() {
        _nickname = nextNickname;
        _bio = nextBio;
        _matric = nextMatric;
        _nicknameCtrl.text = _nickname;
        _editing = false;
      });
    } else {
      setState(() => _editing = true);
    }
  }

  Future<void> _reset() async {
    await NotesDb.instance.saveProfile(
      nickname: _defaultNickname,
      bio: _defaultBio,
      matric: _defaultMatric,
    );
    if (!mounted) return;
    setState(() {
      _nickname = _defaultNickname;
      _bio = _defaultBio;
      _matric = _defaultMatric;
      _nicknameCtrl.text = _nickname;
      _bioCtrl.text = _bio;
      _matricCtrl.text = _matric;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider avatarImage = _pickedPhoto != null
        ? FileImage(_pickedPhoto!)
        : const AssetImage('assets/me.jpg');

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
                  child: CircleAvatar(
                    radius: 48,
                    backgroundImage: avatarImage,
                  ),
                ),
              ),
            ),
            Center(
              child: TextButton.icon(
                onPressed: _takePhoto,
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Take profile photo'),
              ),
            ),
            const SizedBox(height: 8),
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
                'Matric: $_matric',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.black45),
              ),
            ],
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => setState(() {
                _video.value.isPlaying ? _video.pause() : _video.play();
              }),
              child: _videoReady
                  ? AspectRatio(
                      aspectRatio: _video.value.aspectRatio,
                      child: VideoPlayer(_video),
                    )
                  : const Center(child: Text('Loading video...')),
            ),
          ],
        ),
      ),
    );
  }
}