import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart'; // <- ADD

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nickname = 'Guest Student';
  String _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
  String _matric = "202300000";

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  late final VideoPlayerController _video;
  bool _videoReady = false;
  final ImagePicker _picker = ImagePicker();
  File? _profilePhoto;

  bool _editing = false;
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  Future<void> _takeProfilePhoto() async {
    final XFile? photo = await _picker.pickImage(source: ImageSource.camera);

    if (photo == null) return;

    setState(() {
      _profilePhoto = File(photo.path);
    });
  }

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname; // pre-fill from current state
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;

    _video = VideoPlayerController.networkUrl(
      Uri.parse(
        // <- ADD
        'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      ),
    ); // <- ADD
    _video.initialize().then((_) {
      if (!mounted) return;

      setState(() => _videoReady = true);
      _video.play();
    });
  }

  void _resetProfile() {
    setState(() {
      _nickname = 'Guest Student';
      _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
      _matric = "202300000";

      // Reset the text boxes too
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
    _video.dispose(); // <- ADD
    super.dispose();
  }

  void _toggleEdit() {
    setState(() {
      if (_editing) {
        final nicknameInput = _nicknameCtrl.text.trim();

        _nickname = nicknameInput.isEmpty ? 'Guest Student' : nicknameInput;

        // leaving edit mode: copy controller values into state
        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim();

        // Update the nickname box too
        _nicknameCtrl.text = _nickname;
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
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
                      : const AssetImage('assets/profilepicture.jpg')
                            as ImageProvider,
                ),
              ),
            ),

            TextButton.icon(
              onPressed: _takeProfilePhoto,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Take Profile Photo'),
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
              const SizedBox(height: 12),
              Text(
                _matric,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ],

            const SizedBox(height: 12), // <- ADD
            GestureDetector(
              // <- ADD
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
