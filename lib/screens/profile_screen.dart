import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Week 9: Avatar ring colours
  int _ringIndex = 0;

  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  // Assignment 8: Camera profile photo
  final ImagePicker _picker = ImagePicker();

  Uint8List? _profilePhoto;
  bool _takingPhoto = false;

  Future<void> _takePhoto() async {
    if (_takingPhoto) return;

    setState(() {
      _takingPhoto = true;
    });

    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (photo == null) return;

      final bytes = await photo.readAsBytes();

      if (!mounted) return;

      setState(() {
        _profilePhoto = bytes;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile photo updated!')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not take photo: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _takingPhoto = false;
        });
      }
    }
  }

  // Week 10: Campus video player
  late final VideoPlayerController _videoController;
  late final Future<void> _videoFuture;

  @override
  void initState() {
    super.initState();

    _videoController = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      ),
    );

    _videoFuture = _videoController.initialize();
  }

  @override
  void dispose() {
    _videoController.dispose();
    super.dispose();
  }

  // Assignment 8: Profile avatar with camera button
  Widget _buildProfileAvatar() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onDoubleTap: () {
            setState(() {
              _ringIndex = (_ringIndex + 1) % _ringColors.length;
            });
          },
          child: CircleAvatar(
            radius: 55,
            backgroundColor: _ringColors[_ringIndex],
            child: CircleAvatar(
              radius: 48,
              backgroundColor: Colors.indigo,
              backgroundImage: _profilePhoto == null
                  ? null
                  : MemoryImage(_profilePhoto!),
              child: _profilePhoto == null
                  ? const Icon(Icons.person, size: 65, color: Colors.white)
                  : null,
            ),
          ),
        ),

        Positioned(
          right: -5,
          bottom: -5,
          child: Material(
            color: Colors.teal,
            shape: const CircleBorder(),
            elevation: 2,
            child: IconButton(
              tooltip: 'Take profile photo',
              onPressed: _takingPhoto ? null : _takePhoto,
              icon: const Icon(Icons.camera_alt, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  // Week 10: Video player widget
  Widget _buildVideoPlayer() {
    return FutureBuilder<void>(
      future: _videoFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Could not load video. Please check your internet connection.',
              textAlign: TextAlign.center,
            ),
          );
        }

        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(),
          );
        }

        return ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: _videoController,
          builder: (context, value, child) {
            return Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: value.aspectRatio,
                    child: VideoPlayer(_videoController),
                  ),
                ),

                const SizedBox(height: 8),

                VideoProgressIndicator(
                  _videoController,
                  allowScrubbing: true,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),

                const SizedBox(height: 8),

                FilledButton.icon(
                  onPressed: () async {
                    if (value.isPlaying) {
                      await _videoController.pause();
                    } else {
                      if (value.position >= value.duration) {
                        await _videoController.seekTo(Duration.zero);
                      }

                      await _videoController.play();
                    }
                  },
                  icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                  label: Text(value.isPlaying ? 'Pause' : 'Play'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),

            _buildProfileAvatar(),

            const SizedBox(height: 12),

            const Text(
              'Double-tap avatar to change ring colour',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),

            const SizedBox(height: 4),

            const Text(
              'Tap the camera icon to take a profile photo',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),

            const SizedBox(height: 16),

            const Text(
              'Student Name',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 6),

            const Text(
              'KICT Student',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),

            const SizedBox(height: 30),
            const Divider(),

            const ProfileInfoRow(
              icon: Icons.badge_outlined,
              label: 'Matric Number',
              value: 'Your matric number',
            ),

            const ProfileInfoRow(
              icon: Icons.school_outlined,
              label: 'Faculty',
              value:
                  'Kulliyyah of Information and '
                  'Communication Technology',
            ),

            const ProfileInfoRow(
              icon: Icons.menu_book_outlined,
              label: 'Programme',
              value: 'Your programme',
            ),

            const ProfileInfoRow(
              icon: Icons.email_outlined,
              label: 'Email',
              value: 'your.email@example.com',
            ),

            // Week 10: Campus video section
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            const Text(
              'Campus Video',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            const Text(
              'Sample video demonstration',
              style: TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 16),

            _buildVideoPlayer(),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class ProfileInfoRow extends StatelessWidget {
  const ProfileInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 6),
      leading: Icon(icon, color: Colors.indigo),
      title: Text(
        label,
        style: const TextStyle(fontSize: 13, color: Colors.grey),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(fontSize: 16, color: Colors.black87),
      ),
    );
  }
}
