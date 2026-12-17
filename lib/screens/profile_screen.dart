import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Profile data — defaults until the database row is loaded (Week 11).
  String _nickname = 'Muhammad Syahmi Aiman';
  String _bio = 'Computer Science (Network & Security)';
  String _matric = '2311469';

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  bool _editing = false;

  // Week 9 — double-tap the avatar to cycle its ring colour
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  // Week 10 — campus video
  late final VideoPlayerController _video;
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();

    _video = VideoPlayerController.networkUrl(Uri.parse(
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
    ));
    _video.initialize().then((_) {
      if (!mounted) return;
      setState(() => _videoReady = true);
      _video.play();
    });
  }

  /// Week 11 — read the saved profile row (if any) from SQLite.
  Future<void> _loadProfile() async {
    final row = await NotesDb.instance.loadProfile();
    if (!mounted || row == null) return;
    setState(() {
      _nickname = row['nickname'] as String;
      _bio = row['bio'] as String;
      _matric = row['matric'] as String;
    });
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
    _video.dispose();
    super.dispose();
  }

  void _toggleEdit() {
    setState(() {
      if (_editing) {
        // leaving edit mode: copy controller values into state...
        _nickname = _nicknameCtrl.text.trim();
        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim();
        // ...and commit them to the database (Week 11)
        NotesDb.instance.saveProfile(
            nickname: _nickname, bio: _bio, matric: _matric);
      } else {
        // entering edit mode: pre-fill from current state
        _nicknameCtrl.text = _nickname;
        _bioCtrl.text = _bio;
        _matricCtrl.text = _matric;
      }
      _editing = !_editing;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FA),
      appBar: AppBar(
        title: const Text(
          'Profile',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: Icon(_editing ? Icons.check : Icons.edit),
            onPressed: _toggleEdit,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 24),

            // Profile Image Header
            Center(
              child: Column(
                children: [
                  // Week 9 — double-tap changes the ring colour
                  GestureDetector(
                    onDoubleTap: () =>
                        setState(() => _ringIndex = (_ringIndex + 1) % 3),
                    child: Container(
                      width: 108,
                      height: 108,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 54,
                        backgroundColor: _ringColors[_ringIndex], // the ring
                        child: const CircleAvatar(
                          radius: 50,
                          backgroundImage: AssetImage('assets/profile.png'),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (!_editing) ...[
                    Text(
                      _nickname,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _bio,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 24),

            if (_editing) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                        labelText: 'Matric no.',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.badge),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _toggleEdit,
                      icon: const Icon(Icons.save),
                      label: const Text('Save'),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Academic Info Section Card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ACADEMIC INFO',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow(label: 'Student ID', value: _matric),
                      const Divider(height: 24, thickness: 1),
                      _buildInfoRow(label: 'University', value: 'IIUM'),
                    ],
                  ),
                ),
              ),
            ],

            // Week 10 — campus video: tap to pause / resume
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: GestureDetector(
                onTap: () => setState(() {
                  _video.value.isPlaying ? _video.pause() : _video.play();
                }),
                child: _videoReady
                    ? AspectRatio(
                        aspectRatio: _video.value.aspectRatio,
                        child: VideoPlayer(_video),
                      )
                    : const Text('Loading video...',
                        textAlign: TextAlign.center),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // Helper method for clean row key-value rendering
  Widget _buildInfoRow({required String label, required String value}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            color: Colors.black87,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ],
    );
  }
}
