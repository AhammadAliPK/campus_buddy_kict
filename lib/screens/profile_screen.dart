import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import '../services/notes_db.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.active = true});

  final bool active;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _defaultBio =
      'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';

  final _name = TextEditingController(text: 'Guest Student');

  final _bio = TextEditingController(text: _defaultBio);

  final _matric = TextEditingController(text: '2318072');

  bool _busy = true;
  bool _editing = false;
  bool _signingOut = false;
  bool _failed = false;

  final _picker = ImagePicker();

  File? _photo;

  // Week 9: avatar ring colours.
  static const _colours = [Colors.teal, Colors.amber, Colors.purple];

  int _ring = 0;

  // Week 10: video player.
  final _video = VideoPlayerController.networkUrl(
    Uri.parse(
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
    ),
  );

  bool _started = false;
  bool _ready = false;
  bool _videoError = false;
  bool _resume = false;

  @override
  void initState() {
    super.initState();

    _load();

    if (widget.active) {
      _startVideo();
    }
  }

  // Week 11: load the saved profile from SQLite.
  Future<void> _load() async {
    setState(() => _busy = true);

    try {
      final row = await NotesDb.instance.profile();

      if (!mounted) return;

      if (row != null) {
        _name.text = row['nickname'] as String;
        _bio.text = row['bio'] as String;
        _matric.text = row['matric'] as String;
      }

      _failed = false;
    } catch (e) {
      _failed = true;

      debugPrint('Profile: $e');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // Week 11: save profile changes to SQLite.
  Future<void> _toggleEdit() async {
    if (!_editing) {
      setState(() => _editing = true);
      return;
    }

    if (_busy) return;

    setState(() => _busy = true);

    _name.text = _name.text.trim().isEmpty
        ? 'Guest Student'
        : _name.text.trim();

    _bio.text = _bio.text.trim();
    _matric.text = _matric.text.trim();

    try {
      await NotesDb.instance.saveProfile(_name.text, _bio.text, _matric.text);

      if (mounted) {
        setState(() => _editing = false);
      }
    } catch (e) {
      _message('Could not save your profile. Please retry.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // Week 12: sign out using Firebase.
  Future<void> _signOut() async {
    if (_signingOut) return;

    setState(() => _signingOut = true);

    try {
      await FirebaseAuth.instance.signOut();

      // AuthGate automatically returns to sign-in.
    } catch (_) {
      _message('Could not sign out. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _signingOut = false);
      }
    }
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  // Week 10: profile camera.
  Future<void> _takePhoto() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        requestFullMetadata: false,
      );

      if (mounted && photo != null) {
        setState(() => _photo = File(photo.path));
      }
    } catch (e) {
      _message(
        'Could not open the camera. '
        'Check camera access in Settings.',
      );
    }
  }

  Future<void> _startVideo() async {
    _started = true;

    try {
      await _video.initialize();

      if (!mounted) return;

      setState(() => _ready = true);

      if (widget.active) {
        await _video.play();
      } else {
        _resume = true;
      }
    } catch (e) {
      if (mounted) {
        setState(() => _videoError = true);
      }
    }
  }

  @override
  void didUpdateWidget(ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.active == widget.active) {
      return;
    }

    if (!widget.active && _ready) {
      _resume = _video.value.isPlaying;
      _video.pause();
    } else if (widget.active && !_started) {
      _startVideo();
    } else if (widget.active && _ready && _resume) {
      _video.play();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _matric.dispose();
    _video.dispose();

    super.dispose();
  }

  Widget _field(TextEditingController ctrl, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: TextField(
        controller: ctrl,

        enabled: !_busy,

        maxLines: ctrl == _bio ? 3 : 1,

        keyboardType: ctrl == _matric ? TextInputType.number : null,

        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),

        actions: [
          // Edit and save profile.
          IconButton(
            onPressed: _busy || _failed || _signingOut ? null : _toggleEdit,

            icon: Icon(_editing ? Icons.check : Icons.edit),
          ),

          // Week 12: sign-out button.
          IconButton(
            tooltip: 'Sign out',

            onPressed: _signingOut || _busy ? null : _signOut,

            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),

        children: [
          Center(
            child: GestureDetector(
              onDoubleTap: () {
                setState(() {
                  _ring = (_ring + 1) % _colours.length;
                });
              },

              child: CircleAvatar(
                radius: 52,

                backgroundColor: _colours[_ring],

                child: CircleAvatar(
                  radius: 48,

                  backgroundImage: const AssetImage('assets/profile.jfif'),

                  foregroundImage: _photo == null ? null : FileImage(_photo!),
                ),
              ),
            ),
          ),

          TextButton.icon(
            onPressed: _takePhoto,

            icon: const Icon(Icons.photo_camera_outlined),

            label: const Text('Take profile photo'),
          ),

          if (_busy) const LinearProgressIndicator(),

          if (_failed)
            TextButton(
              onPressed: _busy ? null : _load,

              child: const Text('Retry loading profile'),
            )
          else if (_editing) ...[
            _field(_name, 'Nickname'),

            _field(_bio, 'Bio'),

            _field(_matric, 'Matric Number'),

            FilledButton(
              onPressed: _busy ? null : _toggleEdit,

              child: const Text('Save'),
            ),

            TextButton(
              onPressed: _busy
                  ? null
                  : () {
                      _name.text = 'Guest Student';
                      _bio.text = _defaultBio;
                    },

              child: const Text('Reset'),
            ),
          ] else if (!_busy) ...[
            Text(
              _name.text,

              textAlign: TextAlign.center,

              style: Theme.of(context).textTheme.headlineSmall,
            ),

            // Week 12: display the signed-in email.
            Text(
              FirebaseAuth.instance.currentUser?.email ?? '',

              textAlign: TextAlign.center,

              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),

            const SizedBox(height: 8),

            Text(_bio.text, textAlign: TextAlign.center),

            Text(_matric.text, textAlign: TextAlign.center),
          ],

          const SizedBox(height: 16),

          if (_videoError)
            const Text(
              'Video unavailable. '
              'Check your internet connection.',
            )
          else if (!_ready)
            const Text('Loading video...', textAlign: TextAlign.center)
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

                      builder: (_, v, child) {
                        return v.isPlaying
                            ? const SizedBox.shrink()
                            : const Icon(
                                Icons.play_circle_fill,
                                color: Colors.white,
                                size: 48,
                              );
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
