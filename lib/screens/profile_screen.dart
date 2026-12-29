import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _ringIndex = 0;
  final List<Color> _ringColors = const [
    Colors.teal,
    Colors.amber,
    Colors.purple,
  ];

  late final VideoPlayerController _videoController;
  bool _videoReady = false;
  String? _videoError;

  static const String _videoAssetPath = 'assets/videos/reel.mp4';

  @override
  void initState() {
    super.initState();
    _videoController = VideoPlayerController.asset(_videoAssetPath)
      ..setLooping(true)
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() => _videoReady = true);
      }).catchError((Object error) {
        if (!mounted) return;
        setState(() => _videoError = error.toString());
      });
  }

  @override
  void dispose() {
    _videoController.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    if (!_videoReady) return;
    setState(() {
      if (_videoController.value.isPlaying) {
        _videoController.pause();
      } else {
        _videoController.play();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = _videoReady && _videoController.value.isPlaying;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 12),
          Center(
            child: Column(
              children: [
                GestureDetector(
                  onDoubleTap: () => setState(
                    () => _ringIndex = (_ringIndex + 1) % _ringColors.length,
                  ),
                  child: CircleAvatar(
                    radius: 52,
                    backgroundColor: _ringColors[_ringIndex],
                    child: const CircleAvatar(
                      radius: 48,
                      backgroundImage: NetworkImage('https://picsum.photos/200'),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Double-tap avatar to change ring colour'),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: _videoReady
                      ? _videoController.value.aspectRatio
                      : 16 / 9,
                  child: _videoError != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Could not load video\n$_videoError',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : _videoReady
                          ? VideoPlayer(_videoController)
                          : const Center(child: CircularProgressIndicator()),
                ),
                ListTile(
                  title: const Text('Campus reel'),
                  subtitle: Text(
                    _videoError != null
                        ? 'Asset video unavailable'
                        : _videoReady
                            ? 'Tap play to preview'
                            : 'Loading video...',
                  ),
                  trailing: IconButton(
                    icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
                    onPressed: _videoReady ? _togglePlayPause : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
