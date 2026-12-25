import 'dart:async';
import 'dart:io';

import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.isVisible = true});

  final bool isVisible;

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
  bool _loadingProfile = true;
  bool _savingProfile = false;
  int _ringIndex = 0;
  static const _ringColors = [Colors.teal, Colors.amber, Colors.purple];
  VideoPlayerController? _video;
  bool _videoFailed = false;
  final _imagePicker = ImagePicker();
  File? _profilePhoto;
  bool _takingPhoto = false;

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname; // pre-fill from current state
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;
    unawaited(_loadProfile());
    if (Platform.isAndroid) unawaited(_restoreCameraResult());
    if (widget.isVisible) unawaited(_startVideo());
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await NotesDb.instance.loadProfile();
      if (!mounted || profile == null) return;
      _nicknameCtrl.text = _nickname = profile['nickname'] as String;
      _bioCtrl.text = _bio = profile['bio'] as String;
      _matricCtrl.text = _matric = profile['matric'] as String;
    } catch (error) {
      debugPrint('Could not load the profile: $error');
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  Future<void> _restoreCameraResult() async {
    try {
      final result = await _imagePicker.retrieveLostData();
      final files = result.files;
      if (mounted && files != null && files.isNotEmpty) {
        setState(() => _profilePhoto = File(files.first.path));
      }
    } catch (error) {
      debugPrint('Could not recover the camera photo: $error');
    }
  }

  Future<void> _takePhoto() async {
    setState(() => _takingPhoto = true);
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1000,
        requestFullMetadata: false,
      );
      if (mounted && photo != null) {
        setState(() => _profilePhoto = File(photo.path));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not open the camera. Check camera access in Settings.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _takingPhoto = false);
    }
  }

  Future<void> _startVideo() async {
    final video = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      ),
    );
    _video = video;
    try {
      await video.initialize();
      if (!mounted) return;
      setState(() {});
      if (widget.isVisible) await video.play();
    } catch (_) {
      if (mounted) setState(() => _videoFailed = true);
    }
  }

  Future<void> _setPlayback(bool play) async {
    final video = _video;
    if (video == null || !video.value.isInitialized) return;
    try {
      if (play) {
        await video.play();
      } else {
        await video.pause();
      }
    } catch (_) {
      if (mounted) setState(() => _videoFailed = true);
    }
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible == oldWidget.isVisible) return;
    if (widget.isVisible && _video == null) {
      unawaited(_startVideo());
    } else {
      unawaited(_setPlayback(widget.isVisible));
    }
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
    final video = _video;
    if (video != null) unawaited(video.dispose());
    super.dispose();
  }

  Future<void> _toggleEdit() async {
    if (!_editing) {
      setState(() => _editing = true);
      return;
    }

    final typedNickname = _nicknameCtrl.text.trim();
    final nickname = typedNickname.isEmpty ? 'Guest Student' : typedNickname;
    final bio = _bioCtrl.text.trim();
    final matric = _matricCtrl.text.trim();
    setState(() => _savingProfile = true);
    try {
      await NotesDb.instance.saveProfile(
        nickname: nickname,
        bio: bio,
        matric: matric,
      );
      if (!mounted) return;
      setState(() {
        _nickname = nickname;
        if (typedNickname.isEmpty) _nicknameCtrl.text = nickname;
        _bio = bio;
        _matric = matric;
        _editing = false;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save profile. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  void _toggleReset() {
    setState(() {
      _nickname = 'Guest Student';
      _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
      _matric = '202300000';
      _nicknameCtrl.text = _nickname;
      _bioCtrl.text = _bio;
      _matricCtrl.text = _matric;
    });
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    final photo = _profilePhoto;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: Icon(_editing ? Icons.check : Icons.edit),
            onPressed: _loadingProfile || _savingProfile ? null : _toggleEdit,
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
                onDoubleTap: () => setState(() {
                  _ringIndex = (_ringIndex + 1) % _ringColors.length;
                }),
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: _ringColors[_ringIndex],
                  child: CircleAvatar(
                    radius: 48,
                    backgroundImage: photo == null
                        ? const AssetImage('assets/Artanis.jpg')
                        : FileImage(photo),
                  ),
                ),
              ),
            ),
            Center(
              child: TextButton.icon(
                onPressed: _takingPhoto ? null : _takePhoto,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Take profile photo'),
              ),
            ),
            const SizedBox(height: 12),
            if (_editing) ...[
              TextField(
                controller: _nicknameCtrl,
                enabled: !_savingProfile,
                decoration: const InputDecoration(
                  labelText: 'Nickname',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _bioCtrl,
                enabled: !_savingProfile,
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
                enabled: !_savingProfile,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Matric Number',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _savingProfile ? null : _toggleEdit,
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _savingProfile ? null : _toggleReset,
                icon: const Icon(Icons.restore),
                label: const Text('Reset'),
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
              const SizedBox(height: 10),
              Text(
                _matric,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ],
            const SizedBox(height: 12),
            if (_videoFailed)
              const Text('Could not load the video.')
            else if (video == null || !video.value.isInitialized)
              const Text('Loading video...')
            else
              ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: video,
                builder: (context, value, child) => Semantics(
                  button: true,
                  label: value.isPlaying ? 'Pause video' : 'Play video',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _setPlayback(!value.isPlaying),
                    child: child,
                  ),
                ),
                child: AspectRatio(
                  aspectRatio: video.value.aspectRatio,
                  child: VideoPlayer(video),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
