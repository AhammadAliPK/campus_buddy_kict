import 'package:campus_buddy_kict/services/notes_db.dart';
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

  static const String _videoAssetPath = 'assets/video/reel.mp4';

  final TextEditingController _nicknameCtrl = TextEditingController();
  final TextEditingController _bioCtrl = TextEditingController();
  final TextEditingController _matricCtrl = TextEditingController();
  bool _editing = false;
  bool _savingProfile = false;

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

    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await NotesDb.instance.getProfile();
    if (!mounted || profile == null) return;
    setState(() {
      _nicknameCtrl.text = profile['nickname'] ?? '';
      _bioCtrl.text = profile['bio'] ?? '';
      _matricCtrl.text = profile['matric'] ?? '';
    });
  }

  Future<void> _toggleEdit() async {
    if (!_editing) {
      setState(() => _editing = true);
      return;
    }

    if (_savingProfile) return;
    setState(() => _savingProfile = true);

    await NotesDb.instance.saveProfile(
      nickname: _nicknameCtrl.text.trim(),
      bio: _bioCtrl.text.trim(),
      matric: _matricCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() {
      _savingProfile = false;
      _editing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile saved')),
    );
  }

  @override
  void dispose() {
    _videoController.dispose();
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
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
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: Icon(_editing ? Icons.check : Icons.edit),
            onPressed: _savingProfile ? null : _toggleEdit,
            tooltip: _editing ? 'Save profile' : 'Edit profile',
          ),
        ],
      ),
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
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _nicknameCtrl,
                    enabled: _editing,
                    decoration: const InputDecoration(labelText: 'Nickname'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _matricCtrl,
                    enabled: _editing,
                    decoration: const InputDecoration(labelText: 'Matric'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _bioCtrl,
                    enabled: _editing,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Bio'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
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
