
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';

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
  bool _editing = false;

  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  // Week 10: Video player
  late final VideoPlayerController _video;
  bool _videoReady = false;

  // Week 10 Homework 3: Camera
  final _picker = ImagePicker();
  File? _photo;

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;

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

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _video.dispose();
    super.dispose();
  }

  // Week 10 Homework 3: Take profile photo
  Future<void> _takePhoto() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
      );

      if (photo == null || !mounted) return;

      setState(() {
        _photo = File(photo.path);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open camera'),
        ),
      );
    }
  }

  void _toggleEdit() {
    setState(() {
      if (_editing) {
        // leaving edit mode: copy controller values into state
        _nickname = _nicknameCtrl.text.trim();
        _bio = _bioCtrl.text.trim();
      }
      _editing = !_editing;
    });
  }

  void _resetText() {
    setState(() {
      _nickname = 'Guest Student';
      _bio =
      'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';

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
            // Week 9 Step 5: Double-tap to change ring colour
            GestureDetector(
              onDoubleTap: () =>
                  setState(() => _ringIndex = (_ringIndex + 1) % 3),
              child: CircleAvatar(
                radius: 52,
                backgroundColor: _ringColors[_ringIndex],
                child: CircleAvatar(
                  radius: 48,
                  backgroundImage: _photo != null
                      ? FileImage(_photo!)
                      : const NetworkImage(
                    'https://picsum.photos/200',
                  ),
                ),
              ),
            ),

            // Week 10 Homework 3: Camera button
            const SizedBox(height: 8),
            Center(
              child: IconButton(
                icon: const Icon(Icons.camera_alt),
                tooltip: 'Take profile photo',
                onPressed: _takePhoto,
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
              ElevatedButton.icon(
                onPressed: _toggleEdit,
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),
              TextButton(
                onPressed: _resetText,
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
            ],

            // Week 10: Video playback
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => setState(() {
                _video.value.isPlaying
                    ? _video.pause()
                    : _video.play();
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
