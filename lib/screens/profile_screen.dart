import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:campus_buddy_kict/data/app_db.dart';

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
  final _matricCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  bool _editing = false;
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];
  String? _photoPath;
  final _picker = ImagePicker();
  late final VideoPlayerController _video;
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname;
    _matricCtrl.text = _matric;
    _bioCtrl.text = _bio;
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
    final row = await AppDb.instance.getProfile();
    if (!mounted) return;
    setState(() {
      _nickname = row['nickname'] as String;
      _bio = row['bio'] as String;
      _matric = (row['matric'] as String?) ?? '';
      _photoPath = row['photo_path'] as String?;
      _ringIndex = (row['ring_index'] as int?) ?? 0;
      _nicknameCtrl.text = _nickname;
      _matricCtrl.text = _matric;
      _bioCtrl.text = _bio;
    });
  }

  Future<void> _persistProfile() async {
    await AppDb.instance.saveProfile(
      nickname: _nickname,
      bio: _bio,
      matric: _matric,
      photoPath: _photoPath,
      ringIndex: _ringIndex,
    );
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
    if (_editing) {
      setState(() {
        _nickname = _nicknameCtrl.text.trim();
        _matric = _matricCtrl.text.trim();
        _bio = _bioCtrl.text.trim();
        _editing = false;
      });
      await _persistProfile();
    } else {
      setState(() => _editing = true);
    }
  }

  Future<void> _takePhoto() async {
    final photo = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 800,
    );
    if (photo != null) {
      setState(() => _photoPath = photo.path);
      await _persistProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasLocalPhoto = _photoPath != null && File(_photoPath!).existsSync();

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
                onDoubleTap: () async {
                  setState(() => _ringIndex = (_ringIndex + 1) % 3);
                  await _persistProfile();
                },
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: _ringColors[_ringIndex],
                  child: CircleAvatar(
                    radius: 48,
                    backgroundImage: hasLocalPhoto
                        ? FileImage(File(_photoPath!))
                        : const NetworkImage('https://picsum.photos/200')
                              as ImageProvider,
                  ),
                ),
              ),
            ),
            Center(
              child: TextButton.icon(
                onPressed: _takePhoto,
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Take photo'),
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
                controller: _matricCtrl,
                decoration: const InputDecoration(
                  labelText: 'Matric No.',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge_outlined),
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
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              if (_matric.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Matric: $_matric',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge,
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
