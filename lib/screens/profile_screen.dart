import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _editing = false;
  String _nickname = 'Guest Student';
  String _bio = 'Kulliyyah of ICT · Year 2 · Loves nasi ayam and clean code';
  String _matric = '2315641';

  late final TextEditingController _nameController;
  late final TextEditingController _bioController;
  late final TextEditingController _matricController;

  // Week 9: double-tap avatar ring color
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  // Assignment 8: camera / gallery profile photo
  final _picker = ImagePicker();
  File? _photo;

  // Week 10: video player
  late final VideoPlayerController _video;
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: _nickname);
    _bioController = TextEditingController(text: _bio);
    _matricController = TextEditingController(text: _matric);
    _loadProfile();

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

  Future<void> _loadProfile() async {
    final row = await NotesDb.instance.loadProfile();
    if (row == null || !mounted || _editing) return;
    setState(() {
      _nickname = row['nickname'] as String;
      _bio = row['bio'] as String;
      _matric = row['matric'] as String;
      _nameController.text = _nickname;
      _bioController.text = _bio;
      _matricController.text = _matric;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _matricController.dispose();
    _video.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() => _photo = File(picked.path));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open camera/gallery: $e')),
      );
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take photo'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            if (_photo != null)
              ListTile(
                leading: const Icon(Icons.restore),
                title: const Text('Reset to default photo'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _photo = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _startEditing() {
    _nameController.text = _nickname;
    _bioController.text = _bio;
    _matricController.text = _matric;
    setState(() => _editing = true);
  }

  Future<void> _saveProfile() async {
    final trimmedName = _nameController.text.trim();
    final trimmedBio = _bioController.text.trim();
    final trimmedMatric = _matricController.text.trim();
    final nextName = trimmedName.isEmpty ? 'Guest Student' : trimmedName;

    setState(() {
      _nickname = nextName;
      _bio = trimmedBio;
      _matric = trimmedMatric;
      _editing = false;
    });

    await NotesDb.instance.saveProfile(
      nickname: nextName,
      bio: trimmedBio,
      matric: trimmedMatric,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider avatarImage = _photo != null
        ? FileImage(_photo!) as ImageProvider
        : const AssetImage('assets/profile.jpg');

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onDoubleTap: () =>
                    setState(() => _ringIndex = (_ringIndex + 1) % 3),
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: _ringColors[_ringIndex],
                  child: CircleAvatar(
                    radius: 48,
                    backgroundImage: avatarImage,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _showPhotoOptions,
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                label: const Text('Change photo'),
              ),
              const SizedBox(height: 8),
              if (_editing) ...[
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nickname',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bioController,
                  decoration: const InputDecoration(
                    labelText: 'Bio',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _matricController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Matric number',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => setState(() => _editing = false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _saveProfile,
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ] else ...[
                Text(
                  _nickname,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _bio,
                  style: TextStyle(color: Colors.grey.shade700),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'Matric: $_matric',
                  style: TextStyle(color: Colors.grey.shade600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _startEditing,
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit profile'),
                ),
              ],
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {
                  if (!_videoReady) return;
                  setState(() {
                    _video.value.isPlaying ? _video.pause() : _video.play();
                  });
                },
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
      ),
    );
  }
}