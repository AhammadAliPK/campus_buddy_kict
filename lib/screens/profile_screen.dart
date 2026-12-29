import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart'; // Week 10
import 'package:campus_buddy_kict/services/notes_db.dart'; // Week 11

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Week 9 — double-tap the photo to change its ring colour
  int _ringIndex = 0;
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

  // Week 11 — profile data (defaults until the database answers)
  String _nickname = 'Muhammad Syahmi Aiman';
  String _bio = 'Computer Science (Network & Security)';
  String _matric = '2311469';
  bool _editing = false;
  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();

  // Week 10 — a video controller this screen owns
  late final VideoPlayerController _video;
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _loadProfile(); // Week 11

    _video = VideoPlayerController.networkUrl(Uri.parse(
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
    ));
    _video.initialize().then((_) {
      if (!mounted) return;
      setState(() => _videoReady = true);
      _video.setLooping(true);
      _video.play();
    });
  }

  /// Week 11 — read the saved profile (if any) from SQLite
  Future<void> _loadProfile() async {
    final row = await NotesDb.instance.loadProfile();
    if (row == null || !mounted) return; // nothing saved yet -> keep defaults
    setState(() {
      _nickname = row['nickname'] as String;
      _bio = row['bio'] as String;
      _matric = row['matric'] as String;
    });
  }

  /// Week 11 — ✏️ starts editing, ✔️ saves to the screen AND the database
  Future<void> _toggleEdit() async {
    if (!_editing) {
      _nicknameCtrl.text = _nickname; // pre-fill the boxes
      _bioCtrl.text = _bio;
      _matricCtrl.text = _matric;
      setState(() => _editing = true);
      return;
    }
    final nickname = _nicknameCtrl.text.trim();
    setState(() {
      _nickname = nickname.isEmpty ? 'Guest Student' : nickname;
      _bio = _bioCtrl.text.trim();
      _matric = _matricCtrl.text.trim();
      _editing = false;
    });
    await NotesDb.instance.saveProfile(
      nickname: _nickname,
      bio: _bio,
      matric: _matric,
    );
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
    _video.dispose(); // Week 10
    super.dispose();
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
          // Week 11 — edit / save
          IconButton(
            icon: Icon(_editing ? Icons.check : Icons.edit,
                color: Colors.black),
            tooltip: _editing ? 'Save' : 'Edit profile',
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
                  GestureDetector(
                    onDoubleTap: () => setState(
                        () => _ringIndex = (_ringIndex + 1) % 3),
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
                  if (_editing) ...[
                    // ---- edit mode: three boxes ----
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          TextField(
                            controller: _nicknameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Name / nickname',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.person),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _bioCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Programme / bio',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _matricCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Student ID (matric)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // ---- view mode ----
                    Text(
                      _nickname,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _bio,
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

            // Week 10 — campus video: tap to pause / resume
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: () => setState(() {
                  _video.value.isPlaying ? _video.pause() : _video.play();
                }),
                child: _videoReady
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AspectRatio(
                          aspectRatio: _video.value.aspectRatio,
                          child: VideoPlayer(_video),
                        ),
                      )
                    : const Text('Loading video...'),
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
          style: const TextStyle(fontSize: 16, color: Colors.black87),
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