
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _nickname = 'Nor Nadhira';
  String _bio =
      'Computer Science student who enjoys learning, building apps, and exploring new ideas.';

  final _nicknameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();

  bool _editing = false;

  // Week 9: Avatar ring colours.
  int _ringIndex = 0;
  final List<Color> _ringColors = [
    Colors.teal,
    Colors.amber,
    Colors.purple,
  ];

  // Week 10: Campus video controller.
  late final VideoPlayerController _video;
  bool _videoReady = false;
  String? _videoError;

  @override
  void initState() {
    super.initState();

    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;

    // Initialise the campus video.
    _video = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      ),
    );

    _initialiseVideo();
  }

  Future<void> _initialiseVideo() async {
    try {
      await _video.initialize();

      if (!mounted) return;

      setState(() {
        _videoReady = true;
      });

      await _video.setVolume(0);
      await _video.play();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _videoError =
            'Unable to load video. Please check your internet connection.';
      });
    }
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _video.dispose();
    super.dispose();
  }

  // Week 12: Firebase sign out.
  Future<void> _signOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Are you sure you want to sign out of Campus Buddy KICT?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (shouldSignOut != true) return;

    await FirebaseAuth.instance.signOut();

    // AuthGate automatically displays SignInScreen.
  }

  void _toggleEdit() {
    setState(() {
      if (_editing) {
        if (_nicknameCtrl.text.trim().isNotEmpty) {
          _nickname = _nicknameCtrl.text.trim();
        }

        _bio = _bioCtrl.text.trim();
      } else {
        _nicknameCtrl.text = _nickname;
        _bioCtrl.text = _bio;
      }

      _editing = !_editing;
    });
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: Color(0xFF007C80),
        ),
      ),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFDDF5F2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF007C80),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Week 10: Campus video section.
  Widget _buildCampusVideo() {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Campus Moments'),

            const Text(
              'Take a little break and enjoy this campus video.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),

            const SizedBox(height: 14),

            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                color: const Color(0xFFE5F5F3),
                child: _videoReady
                    ? AspectRatio(
                        aspectRatio: _video.value.aspectRatio,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            VideoPlayer(_video),

                            ValueListenableBuilder<VideoPlayerValue>(
                              valueListenable: _video,
                              builder: (context, value, child) {
                                return IconButton(
                                  onPressed: () {
                                    setState(() {
                                      if (value.isPlaying) {
                                        _video.pause();
                                      } else {
                                        if (value.position >=
                                            value.duration) {
                                          _video.seekTo(Duration.zero);
                                        }
                                        _video.play();
                                      }
                                    });
                                  },
                                  icon: Icon(
                                    value.isPlaying
                                        ? Icons.pause_circle_filled
                                        : Icons.play_circle_fill,
                                    color: Colors.white,
                                    size: 55,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(35),
                        child: Column(
                          children: [
                            Icon(
                              _videoError == null
                                  ? Icons.video_library_rounded
                                  : Icons.error_outline_rounded,
                              size: 40,
                              color: const Color(0xFF007C80),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _videoError ?? 'Loading campus video...',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF007C80),
                              ),
                            ),
                            if (_videoError == null) ...[
                              const SizedBox(height: 12),
                              const CircularProgressIndicator(
                                color: Color(0xFF009FA3),
                              ),
                            ],
                          ],
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 10),

            const Row(
              children: [
                Icon(
                  Icons.touch_app_rounded,
                  size: 16,
                  color: Color(0xFF007C80),
                ),
                SizedBox(width: 6),
                Text(
                  'Tap the video to play or pause.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            tooltip: _editing ? 'Save profile' : 'Edit profile',
            icon: Icon(
              _editing ? Icons.check : Icons.edit_outlined,
            ),
            onPressed: _toggleEdit,
          ),

          // Week 12: Sign out button.
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Profile header.
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF009FA3),
                    Color(0xFF007C80),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  GestureDetector(
                    onDoubleTap: () {
                      setState(() {
                        _ringIndex =
                            (_ringIndex + 1) % _ringColors.length;
                      });
                    },
                    child: CircleAvatar(
                      radius: 45,
                      backgroundColor: _ringColors[_ringIndex],
                      child: CircleAvatar(
                        radius: 39,
                        backgroundColor: const Color(0xFFDDF5F2),
                        child: Text(
                          _nickname.trim().isEmpty
                              ? 'S'
                              : _nickname.trim()[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF007C80),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Double-tap photo to change ring colour',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (_editing)
                    TextField(
                      controller: _nicknameCtrl,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        labelText: 'Display name',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    )
                  else
                    Text(
                      _nickname,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                  const SizedBox(height: 8),

                  const Text(
                    'Computer Science Student',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 4),

                  const Text(
                    'IIUM · KICT',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Week 12: Firebase account information.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('Account Information'),

                    _infoTile(
                      icon: Icons.email_outlined,
                      title: 'Signed-in Email',
                      value: currentUser?.email ?? 'No email available',
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // About Me.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('About Me'),

                    if (_editing)
                      TextField(
                        controller: _bioCtrl,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Your bio',
                          alignLabelWithHint: true,
                        ),
                      )
                    else
                      Text(
                        _bio,
                        style: const TextStyle(
                          height: 1.6,
                          fontSize: 14,
                        ),
                      ),

                    if (_editing) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _toggleEdit,
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Save Changes'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Student information.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('Student Information'),

                    _infoTile(
                      icon: Icons.school_outlined,
                      title: 'University',
                      value:
                          'International Islamic University Malaysia',
                    ),

                    _infoTile(
                      icon: Icons.account_balance_outlined,
                      title: 'Kulliyyah',
                      value:
                          'Kulliyyah of Information and Communication Technology',
                    ),

                    _infoTile(
                      icon: Icons.computer_outlined,
                      title: 'Programme',
                      value:
                          'Bachelor of Computer Science (Software Engineering)',
                    ),

                    _infoTile(
                      icon: Icons.auto_stories_outlined,
                      title: 'Current Project',
                      value: 'Final Year Project II',
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Week 10: Campus video.
            _buildCampusVideo(),

            const SizedBox(height: 20),

            const Center(
              child: Text(
                'Made for IIUM students 🩵',
                style: TextStyle(
                  color: Colors.black45,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
