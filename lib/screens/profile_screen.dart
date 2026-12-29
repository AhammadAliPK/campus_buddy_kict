import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../services/notes_db.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';

class ProfileScreen extends StatefulWidget {
  final bool enableVideo;

  const ProfileScreen({super.key, this.enableVideo = true});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final VideoPlayerController _video;
  bool _videoReady = false;
  String _nickname = 'Guest Student';
  String _bio = 'Kuliyyah of ICT · Year 4 · Loves nasi ayam and clean code.';
  String _matric = '2311586';

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  File? _profileImage;

  Future<void> _loadProfile() async {
    final profile = await NotesDb.instance.getProfile();

    if (!mounted) return;

    if (profile != null) {
      setState(() {
        _nickname = profile['nickname'] as String;
        _bio = profile['bio'] as String;
        _matric = profile['matric'] as String;

        _nicknameCtrl.text = _nickname;
        _bioCtrl.text = _bio;
        _matricCtrl.text = _matric;
      });
    }
  }

  bool _editing = false;
  int _ringIndex = 0;

  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  @override
  void initState() {
    super.initState();

    _nicknameCtrl.text = _nickname;
    _matricCtrl.text = _matric;
    _bioCtrl.text = _bio;
    _loadProfile();

    if (widget.enableVideo) {
      _video = VideoPlayerController.networkUrl(
        Uri.parse(
          'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
        ),
      );

      _video.initialize().then((_) {
        if (!mounted) return;

        setState(() {
          _videoReady = true;
        });

        _video.play();
      });
    }
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
    if (widget.enableVideo) {
      _video.dispose();
    }
    super.dispose();
  }

  Future<void> _toggleEdit() async {
    if (_editing) {
      final nickname = _nicknameCtrl.text.trim().isEmpty
          ? 'Guest Student'
          : _nicknameCtrl.text.trim();

      final bio = _bioCtrl.text.trim();
      final matric = _matricCtrl.text.trim();

      await NotesDb.instance.saveProfile(
        nickname: nickname,
        bio: bio,
        matric: matric,
      );

      if (!mounted) return;

      setState(() {
        _nickname = nickname;
        _bio = bio;
        _matric = matric;
        _nicknameCtrl.text = _nickname;
        _editing = false;
      });
    } else {
      setState(() {
        _editing = true;
      });
    }
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _takeProfilePhoto() async {
    final XFile? photo = await _picker.pickImage(source: ImageSource.camera);

    if (photo == null) return;

    setState(() {
      _profileImage = File(photo.path);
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
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
            onPressed: _signOut,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onDoubleTap: () {
                setState(() {
                  _ringIndex = (_ringIndex + 1) % 3;
                });
              },
              child: CircleAvatar(
                radius: 54,
                backgroundColor: _ringColors[_ringIndex],
                child: CircleAvatar(
                  radius: 48,
                  backgroundImage: _profileImage != null
                      ? FileImage(_profileImage!)
                      : const AssetImage('assets/me.jpg') as ImageProvider,
                ),
              ),
            ),

            const SizedBox(height: 8),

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
              TextButton(
                onPressed: () {
                  setState(() {
                    _nickname = 'Guest Student';
                    _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';

                    _nicknameCtrl.text = _nickname;
                    _bioCtrl.text = _bio;
                  });
                },
                child: const Text('Reset'),
              ),
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 4),
              Text(
                FirebaseAuth.instance.currentUser?.email ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 6),
              Text(
                _matric,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),

              const SizedBox(height: 6),
              Text(
                _bio,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ],

            // Campus video
            const SizedBox(height: 16),

            GestureDetector(
              onTap: () {
                setState(() {
                  if (_video.value.isPlaying) {
                    _video.pause();
                  } else {
                    _video.play();
                  }
                });
              },
              child: _videoReady
                  ? AspectRatio(
                      aspectRatio: _video.value.aspectRatio,
                      child: VideoPlayer(_video),
                    )
                  : const Center(child: CircularProgressIndicator()),
            ),
          ],
        ),
      ),
    );
  }
}
