import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';                  // <- ADD

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  
  String _nickname = 'Guest Student';
  String _bio =
      'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
  String _matric = '202300000';
  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  bool _editing = false;
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];
  late final VideoPlayerController _video;                       // <- ADD
  bool _videoReady = false;                                      // <- ADD

  // Week 10 Assignment 8 (3): a real profile photo from the camera.
  // Why it vanishes after a restart: the photo's file path is only kept in
  // this screen's memory (the State), and nothing saves it to storage, so
  // when the app restarts the State starts fresh and the photo is forgotten.
  File? _photo;

  Future<void> _takePhoto() async {
    final photo = await ImagePicker().pickImage(source: ImageSource.camera);
    if (photo == null) return; // closed the camera without a photo
    setState(() => _photo = File(photo.path));
  }

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname;   // pre-fill from current state
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;
    _video = VideoPlayerController.networkUrl(Uri.parse(          // <- ADD
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
    ));                                                           // <- ADD
    _video.initialize().then((_) {                                // <- ADD
      setState(() => _videoReady = true);                         // <- ADD
      _video.play();                                              // <- ADD
    });                                                           // <- ADD
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
    _video.dispose();                                             // <- ADD
    super.dispose();
  }

  void _toggleEdit() {
    setState(() {
      if (_editing) {
        // leaving edit mode: copy controller values into state

        if(_nicknameCtrl.text.trim().isEmpty){
          _nickname = 'Guest Student';
          _nicknameCtrl.text = _nickname;
        }
        else{
          _nickname = _nicknameCtrl.text.trim();
          }

        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim();
      }
      _editing = !_editing;
    });
  }

  void _toggleReset() {
    setState(() {
        _nickname = 'Guest Student';
        _bio =
      'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
        _matric = '202300000';
        _nicknameCtrl.text = _nickname;
        _bioCtrl.text = _bio;
        _matricCtrl.text = _matric; 
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton( // Week 10 Assignment 8 (3)
            icon: const Icon(Icons.photo_camera),
            tooltip: 'Take profile photo',
            onPressed: _takePhoto,
          ),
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
                  backgroundColor: _ringColors[_ringIndex], // the ring
                  child: CircleAvatar(
                    radius: 48,
                    backgroundImage: _photo != null
                        ? FileImage(_photo!) // the camera photo
                        : const AssetImage('assets/me.jpg') as ImageProvider,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_editing ) ...[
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
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _toggleEdit,
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),
              TextButton(
                onPressed: _toggleReset,
                child: const Text('Reset'),
              ),
            ] else ...[
              Text(_nickname,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(_bio,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 10),
              Text(_matric,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54, fontSize: 12)),
            ],
            const SizedBox(height: 12),                           // <- ADD
            GestureDetector(                                      // <- ADD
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
            ),                                                    // <- ADD
          ],
        ),
      ),
    );
  }
}