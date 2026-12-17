// Muhammad Naqib bin Rosli · 2310795
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const String _defaultNickname = 'Naqib';
  static const String _defaultBio =
      'Kuliyyah of ICT · BCS (Network & Security) · Loves clean code.';
  static const String _matric = '2310795';

  String _nickname = _defaultNickname;
  String _bio = _defaultBio;

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();

  bool _editing = false;

  // Week 9: avatar ring colour
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  // Week 10: campus video
  late final VideoPlayerController _video;
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;
    _loadProfile(); // Week 11: read the saved profile

    _video = VideoPlayerController.networkUrl(Uri.parse(
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
    ));
    _video.initialize().then((_) {
      if (!mounted) return;
      setState(() => _videoReady = true);
      _video.play();
    });
  }

  // Week 11: load nickname + bio from SQLite (first run: nothing saved yet)
  Future<void> _loadProfile() async {
    final row = await NotesDb.instance.loadProfile();
    if (row == null || !mounted) return;
    setState(() {
      _nickname = row['nickname'] as String;
      _bio = row['bio'] as String;
      _nicknameCtrl.text = _nickname;
      _bioCtrl.text = _bio;
    });
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _video.dispose();
    super.dispose();
  }

  void _toggleEdit() {
    final wasEditing = _editing;
    setState(() {
      if (_editing) {
        final nick = _nicknameCtrl.text.trim();
        _nickname = nick.isEmpty ? _defaultNickname : nick;
        _bio = _bioCtrl.text.trim();
        _nicknameCtrl.text = _nickname;
      }
      _editing = !_editing;
    });
    // Week 11: the Week 3 "save" moment now also writes to the database
    if (wasEditing) {
      NotesDb.instance.saveProfile(
        nickname: _nickname,
        bio: _bio,
        matric: _matric,
      );
    }
  }

  void _reset() {
    setState(() {
      _nickname = _defaultNickname;
      _bio = _defaultBio;
      _nicknameCtrl.text = _defaultNickname;
      _bioCtrl.text = _defaultBio;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: Icon(_editing ? Icons.check : Icons.edit),
            tooltip: _editing ? 'Save' : 'Edit',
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
                  child: const CircleAvatar(
                    radius: 48,
                    backgroundImage: AssetImage('assets/me.jpg'),
                  ),
                ),
              ),
            ),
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
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _toggleEdit,
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),
              TextButton(
                onPressed: _reset,
                child: const Text('Reset'),
              ),
            ] else ...[
              Text(
                _nickname,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Matric: $_matric',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 6),
              Text(
                _bio,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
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
                  : const Center(child: Text('Loading video...')),
            ),
          ],
        ),
      ),
    );
  }
}