import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
  bool _profileLoading = true;
  bool _profileSaving = false;
  bool _signingOut = false;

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
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await NotesDb.instance.loadProfile();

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
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to load profile: $e')));
    } finally {
      if (mounted) {
        setState(() => _profileLoading = false);
      }
    }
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
  Future<void> _toggleEdit() async {
    if (_profileLoading || _profileSaving) return;

    if (!_editing) {
      setState(() => _editing = true);
      return;
    }

    final enteredNickname = _nicknameCtrl.text.trim();

    final nickname = enteredNickname.isEmpty
        ? 'Guest Student'
        : enteredNickname;

    final bio = _bioCtrl.text.trim();
    final matric = _matricCtrl.text.trim();

    setState(() => _profileSaving = true);

    try {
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

        _nicknameCtrl.text = nickname;
        _editing = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile saved')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to save profile: $e')));
    } finally {
      if (mounted) {
        setState(() => _profileSaving = false);
      }
    }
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

  Future<void> _signOut() async {
    if (_signingOut || _profileSaving) return;

    setState(() => _signingOut = true);

    try {
      await FirebaseAuth.instance.signOut();

      // AuthGate automatically returns to SignInScreen.
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to sign out. Try again.')),
      );
    } finally {
      if (mounted) {
        setState(() => _signingOut = false);
      }
    }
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
            onPressed: _profileLoading || _profileSaving || _signingOut
                ? null
                : _toggleEdit,
          ),

          // Week 12: Sign out
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: _signingOut || _profileSaving ? null : _signOut,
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
                enabled: !_profileSaving,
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
                enabled: !_profileSaving,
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
                enabled: !_profileSaving,
                decoration: const InputDecoration(
                  labelText: 'Matric Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge),
                ),
              ),

              const SizedBox(height: 12),

              ElevatedButton.icon(
                onPressed: _profileLoading || _profileSaving
                    ? null
                    : _toggleEdit,
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),

              TextButton(
                onPressed: _profileSaving
                    ? null
                    : () {
                        _nicknameCtrl.text = 'Guest Student';

                        _bioCtrl.text = 'Kuliyyah of ICT · Year 4 · Loves nasi ayam gepuk and caramel macchiato.';

                        _matricCtrl.text = '2310400';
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

              // Week 12: Signed-in account
              Text(
                FirebaseAuth.instance.currentUser?.email ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.teal, fontSize: 14),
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
