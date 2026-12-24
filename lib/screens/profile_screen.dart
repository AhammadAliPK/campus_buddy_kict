import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
class ProfileScreen extends StatefulWidget {
 const ProfileScreen({super.key});
 @override
 State<ProfileScreen> createState() => _ProfileScreenState();
}
class _ProfileScreenState extends State<ProfileScreen> {
 String _nickname = 'Guest Student';
 String _bio =
 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
 String _matric = '2312983';
 final _nicknameCtrl = TextEditingController();
 final _bioCtrl = TextEditingController();
 final _matricCtrl = TextEditingController();
 bool _editing = false;
 int _ringIndex = 0; // week 9: double-tap cycles the ring colour
 final _ringColors = [Colors.teal, Colors.amber, Colors.purple];

 @override
 void initState() {
 super.initState();
 _nicknameCtrl.text = _nickname; // pre-fill from current state
 _bioCtrl.text = _bio;
 _matricCtrl.text = _matric;
 // week 10: campus video, owned from initState to dispose
 _video = VideoPlayerController.networkUrl(Uri.parse(
   'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
 ));
 _video.initialize().then((_) {
   if (!mounted) return;
   setState(() => _videoReady = true);
   _video.play();
 }).catchError((Object e) {
   // offline: keep the placeholder instead of crashing
   debugPrint('Video unavailable: $e');
 });
 }

 late final VideoPlayerController _video;
 bool _videoReady = false;

 @override
 void dispose() {
 _video.dispose();
 _nicknameCtrl.dispose();
 _bioCtrl.dispose();
 _matricCtrl.dispose();
 super.dispose();
 }

 void _toggleEdit() {
 setState(() {
 if (_editing) {
 // leaving edit mode: copy controller values into state
final nick = _nicknameCtrl.text.trim();
_nickname = nick.isEmpty ? 'Guest Student' : nick;
_nicknameCtrl.text = _nickname;
 _bio = _bioCtrl.text.trim();
 _matric = _matricCtrl.text.trim();
 }
 _editing = !_editing;
 });
 }

 void _reset() {
  setState(() {
    _nickname = 'Guest Student';
    _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;
  });
}

 @override
 Widget build(BuildContext context) {
 return Scaffold(
 appBar: AppBar(
 title: const Text('My Profile'),
 actions: [
 IconButton(icon: Icon(_editing ? Icons.check : Icons.edit),
 onPressed: _toggleEdit,
 ),
 ],
 ),
 
 body: SingleChildScrollView(
 padding: const EdgeInsets.all(16),
 child: Column(
 crossAxisAlignment: CrossAxisAlignment.stretch,
 children: [
 // Center keeps the ring round inside the stretched Column.
 Center(
   child: GestureDetector(
     onDoubleTap: () =>
         setState(() => _ringIndex = (_ringIndex + 1) % 3),
     child: CircleAvatar(
       radius: 52,
       backgroundColor: _ringColors[_ringIndex],
       child: const CircleAvatar(
         radius: 48,
         backgroundImage: AssetImage('assets/Me.jpeg'),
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
 TextField(                              
  controller: _matricCtrl,
    keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        labelText: 'Matric number',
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
TextButton(
  onPressed: _reset,
  child: const Text('Reset'),
),
 ] else ...[
 Text(_nickname,
 style: Theme.of(context).textTheme.headlineSmall,
 textAlign: TextAlign.center),
 const SizedBox(height: 6),
 Text(_bio,
 textAlign: TextAlign.center,
 style: const TextStyle(color: Colors.black54)),
 const SizedBox(height: 6),               // <-- ADD from here
Text(_matric,
 textAlign: TextAlign.center,
 style: const TextStyle(color: Colors.grey, fontSize: 12)),
 ],
 // week 10: tap the video to pause / resume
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
       : const Text('Loading video...', textAlign: TextAlign.center),
 ),
 ],
 ),
 ),
 );
  }
}
