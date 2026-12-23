import 'dart:io';                                  // <- ADD
import 'package:flutter/foundation.dart';          // <- ADD
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';   // <- ADD
import 'package:video_player/video_player.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nickname = 'Guest Student';
  String _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
  String _matric = '202300000';
  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  bool _editing = false;
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];
  late final VideoPlayerController _video;
  bool _videoReady = false;

  // HW 3: the photo vanishes after a restart because it is only kept in this
  // State object in memory, and nothing saves it to storage.
  ImageProvider? _photo;   // <- ADD

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;
    // pre-fill from current state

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
    _video.dispose();
    super.dispose();
  }

  // HW 3: ADD from here
  Future<void> _takePhoto() async {
    try {
      final photo = await ImagePicker()
          .pickImage(source: ImageSource.camera, maxWidth: 800);
      if (photo == null || !mounted) return; // cancelled
      setState(() {
        // a browser has no File, so web uses the photo's temporary URL
        _photo = kIsWeb
            ? NetworkImage(photo.path)
            : FileImage(File(photo.path));
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open the camera: $e')),
      );
    }
  }
  // HW 3: to here

  void _toggleEdit() {
    setState(() {
      if (_editing) {
        // leaving edit mode: copy controller values into state
        if (_nicknameCtrl.text.trim().isEmpty) {
            _nickname = 'Guest Student';
            _nicknameCtrl.text = 'Guest Student'; // Fix the box too
          } else {
            _nickname = _nicknameCtrl.text;
          }
        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim();
      }
    });
    _editing = !_editing;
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
                  child: CircleAvatar(   // <- UPDATE: no const
                    radius: 48,
                    backgroundImage:                             // <- UPDATE
                        _photo ?? const AssetImage('assets/gambar1.jpg'),
                  ),
                ),
              ),
            ),
            Center(                                            // <- ADD
              child: TextButton.icon(                          // <- ADD
                onPressed: _takePhoto,                         // <- ADD
                icon: const Icon(Icons.camera_alt),            // <- ADD
                label: const Text('Take photo'),               // <- ADD
              ),                                               // <- ADD
            ),                                                 // <- ADD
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
              const SizedBox(height: 8),
              TextField(
                controller: _matricCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Matric Number',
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
                onPressed: () {
                  setState(() {
                    // 1. Reset the displayed text variables
                    _nickname = 'Guest Student';
                    _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
                    _matric = '202300000';

                    // 2. Reset the controllers so the text boxes start clean on the next edit
                    _nicknameCtrl.text = 'Guest Student';
                    _bioCtrl.text = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
                    _matricCtrl.text = '202300000';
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
                style: const TextStyle(color: Colors.grey, fontSize: 14),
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