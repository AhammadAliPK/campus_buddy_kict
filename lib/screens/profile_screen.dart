import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.active = true,
  });

  final bool active;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nickname = 'Guest Student';

  String _bio =
      'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';

  String _matric = '2318072';

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();

  bool _editing = false;

  // Week 9: avatar ring colours.
  static const _ringColours = [
    Colors.teal,
    Colors.amber,
    Colors.purple,
  ];

  int _ringIndex = 0;

  // Assignment 8: camera.
  final _picker = ImagePicker();

  // The photo disappears after restarting because the app
  // stores its temporary file path only in the widget's state.
  File? _photo;

  bool _takingPhoto = false;

  // Week 10: video player.
  late final VideoPlayerController _video;

  bool _videoStarted = false;
  bool _videoReady = false;
  bool _videoError = false;
  bool _resumeVideo = false;

  @override
  void initState() {
    super.initState();

    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;

    _video = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      ),
    );

    if (widget.active) {
      _startVideo();
    }
  }

  // Pause the video when leaving the Profile tab.
  @override
  void didUpdateWidget(ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.active == widget.active) return;

    if (!widget.active && _videoReady) {
      _resumeVideo = _video.value.isPlaying;
      _video.pause();
    } else if (widget.active && !_videoStarted) {
      _startVideo();
    } else if (widget.active && _videoReady && _resumeVideo) {
      _video.play();
    }
  }

  Future<void> _startVideo() async {
    _videoStarted = true;

    try {
      await _video.initialize();

      if (!mounted) return;

      setState(() => _videoReady = true);

      if (widget.active) {
        await _video.play();
      } else {
        _resumeVideo = true;
      }
    } catch (error) {
      debugPrint('Video failed: $error');

      if (mounted) {
        setState(() => _videoError = true);
      }
    }
  }

  // Assignment 8: capture a profile photograph.
  Future<void> _takePhoto() async {
    if (_takingPhoto) return;

    setState(() => _takingPhoto = true);

    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        requestFullMetadata: false,
      );

      if (!mounted || photo == null) return;

      setState(() {
        _photo = File(photo.path);
      });
    } catch (error) {
      debugPrint('Camera failed: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open the camera. '
            'Check camera access in Settings.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _takingPhoto = false);
      }
    }
  }

  @override
  void dispose() {
    _video.dispose();

    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();

    super.dispose();
  }

  void _toggleEdit() {
    setState(() {
      if (_editing) {
        _nickname = _nicknameCtrl.text.trim().isEmpty
            ? 'Guest Student'
            : _nicknameCtrl.text.trim();

        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim();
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
            icon: Icon(
              _editing ? Icons.check : Icons.edit,
            ),
            onPressed: _toggleEdit,
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            // Week 9: double-tap to change the ring colour.
            Center(
              child: GestureDetector(
                onDoubleTap: () {
                  setState(() {
                    _ringIndex =
                        (_ringIndex + 1) % _ringColours.length;
                  });
                },

                child: CircleAvatar(
                  radius: 52,

                  backgroundColor: _ringColours[_ringIndex],

                  child: CircleAvatar(
                    radius: 48,

                    backgroundImage: const AssetImage(
                      'assets/profile.jfif',
                    ),

                    foregroundImage: _photo == null
                        ? null
                        : FileImage(_photo!),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Assignment 8: profile camera button.
            Center(
              child: TextButton.icon(
                onPressed: _takingPhoto ? null : _takePhoto,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Take profile photo'),
              ),
            ),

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

                    _bio =
                        'Kuliyyah of ICT · Year 2 · '
                        'Loves nasi ayam and clean code.';

                    _nicknameCtrl.text = _nickname;
                    _bioCtrl.text = _bio;
                  });
                },
                child: const Text('Reset'),
              ),
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 6),

              Text(
                _bio,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.black54,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                _matric,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Week 10: video player.
            if (_videoError)
              const Text(
                'Video unavailable. Check your internet connection.',
                textAlign: TextAlign.center,
              )
            else if (!_videoReady)
              const Text(
                'Loading video...',
                textAlign: TextAlign.center,
              )
            else
              GestureDetector(
                onTap: () {
                  if (_video.value.isPlaying) {
                    _video.pause();
                  } else {
                    _video.play();
                  }
                },

                child: AspectRatio(
                  aspectRatio: _video.value.aspectRatio,

                  child: Stack(
                    alignment: Alignment.center,

                    children: [
                      VideoPlayer(_video),

                      ValueListenableBuilder<VideoPlayerValue>(
                        valueListenable: _video,

                        builder: (context, value, child) {
                          return value.isPlaying
                              ? const SizedBox.shrink()
                              : const Icon(
                                  Icons.play_circle_fill,
                                  size: 48,
                                  color: Colors.white,
                                );
                        },
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}