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
  String _bio =
      'Kuliyyah of ICT · Year 4 · Loves nasi ayam gepuk and caramel macchiato.';
  String _matric = '2310400';

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();

  bool _editing = false;

  // Week 9: Avatar ring colours
  int _ringIndex = 0;

  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  // Week 10: Video player
  late final VideoPlayerController _video;
  bool _videoReady = false;
  bool _videoError = false;

  // Assignment 8: Profile camera
  final ImagePicker _picker = ImagePicker();
  File? _profilePhoto;

  // The selected photo disappears after restarting because
  // its file reference is stored only in memory and is not
  // saved using persistent storage.

  @override
  void initState() {
    super.initState();

    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;

    // Week 10: Initialise video player
    _video = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      ),
    );

    _initializeVideo();
  }

  // Week 10: Load and automatically play video
  Future<void> _initializeVideo() async {
    try {
      await _video.initialize();

      if (!mounted) return;

      setState(() {
        _videoReady = true;
      });

      await _video.play();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _videoError = true;
      });

      debugPrint('Video error: $e');
    }
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
    _video.dispose();
    super.dispose();
  }

  // Edit and save profile information
  void _toggleEdit() {
    setState(() {
      if (_editing) {
        final enteredNickname = _nicknameCtrl.text.trim();

        _nickname = enteredNickname.isEmpty ? 'Guest Student' : enteredNickname;

        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim();
      }

      _editing = !_editing;
    });
  }

  // Assignment 8: Take a profile photo
  Future<void> _takeProfilePhoto() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );

      if (!mounted || photo == null) return;

      setState(() {
        _profilePhoto = File(photo.path);
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile photo updated')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to open camera: $e')));
    }
  }

  // Week 10: Play or pause video
  Future<void> _toggleVideo() async {
    if (!_videoReady) return;

    if (_video.value.isPlaying) {
      await _video.pause();
    } else {
      await _video.play();
    }

    if (!mounted) return;

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: Icon(_editing ? Icons.check : Icons.edit),
            tooltip: _editing ? 'Save profile' : 'Edit profile',
            onPressed: _toggleEdit,
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Week 9: Double-tap avatar ring
            GestureDetector(
              onDoubleTap: () {
                setState(() {
                  _ringIndex = (_ringIndex + 1) % _ringColors.length;
                });
              },
              child: CircleAvatar(
                radius: 52,
                backgroundColor: _ringColors[_ringIndex],
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: const Color.fromARGB(255, 234, 231, 231),

                  // Assignment 8: Captured profile photo
                  foregroundImage: _profilePhoto != null
                      ? FileImage(_profilePhoto!)
                      : const AssetImage('assets/me.jpg'),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Assignment 8: Camera button
            TextButton.icon(
              onPressed: _takeProfilePhoto,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Take Profile Photo'),
            ),

            const SizedBox(height: 12),

            // Edit profile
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

              TextButton(
                onPressed: () {
                  setState(() {
                    _nickname = 'Guest Student';

                    _bio = 'Kuliyyah of ICT · Year 4 · Loves nasi ayam gepuk and caramel macchiato.';

                    _matric = '2310400';

                    _nicknameCtrl.text = _nickname;
                    _bioCtrl.text = _bio;
                    _matricCtrl.text = _matric;
                  });
                },
                child: const Text('Reset'),
              ),
            ] else ...[
              // Display profile information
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
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],

            const SizedBox(height: 24),

            const Divider(),

            const SizedBox(height: 12),

            // Week 10: Profile video
            const Text(
              'Campus Video',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            if (_videoError)
              const Center(child: Text('Unable to load video'))
            else if (_videoReady)
              GestureDetector(
                onTap: _toggleVideo,
                child: AspectRatio(
                  aspectRatio: _video.value.aspectRatio,
                  child: VideoPlayer(_video),
                ),
              )
            else
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),

            const SizedBox(height: 8),

            if (_videoReady && !_videoError)
              const Text(
                'Tap the video to play or pause',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
