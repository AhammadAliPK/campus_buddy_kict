import 'package:flutter/material.dart'; 
import 'package:video_player/video_player.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';       // <- ADD
import 'package:firebase_auth/firebase_auth.dart'; // <- ADD

class ProfileScreen extends StatefulWidget {  
    const ProfileScreen({super.key});

    @override  
    State<ProfileScreen> createState() => _ProfileScreenState(); 
} 
class _ProfileScreenState extends State<ProfileScreen> {  
    String _nickname = 'Guest Student';  
    String _bio =      
        'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';  
    String _matric = '2318165';

    final _nicknameCtrl = TextEditingController();  
    final _bioCtrl = TextEditingController();
    final _matricCtrl = TextEditingController();    
    bool _editing = false;  
    int _ringIndex = 0; 
    final _ringColors = [Colors.teal, Colors.amber, Colors.purple];
    late final VideoPlayerController _video;              // <- ADD  
    bool _videoReady = false;                             // <- ADD

    @override  
    void initState() {    
        super.initState();    
        _nicknameCtrl.text = _nickname;   // pre-fill from current state    
        _bioCtrl.text = _bio;
        _matricCtrl.text = _matric;
        _loadProfile();        
        _video = VideoPlayerController.networkUrl(Uri.parse(   // <- ADD      
          'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',    ));                                                    // <- ADD    
        _video.initialize().then((_) {                         // <- ADD      
          setState(() => _videoReady = true);                  // <- ADD      
          _video.play();                                       // <- ADD    
        });                                                    // <- ADD
    }  
    @override  
    void dispose() {    
        _nicknameCtrl.dispose();    
        _bioCtrl.dispose();       
        _matricCtrl.dispose();
        _video.dispose();                                     // <- ADD
        super.dispose();  
    }  
    void _toggleEdit() {    
        setState(() {      
            if (_editing) {        // leaving edit mode: copy controller values into state        
              _nickname = _nicknameCtrl.text.trim();
              _nickname = _nickname.isEmpty ? 'Guest Student' : _nickname;        
              _bio = _bioCtrl.text.trim();      
              _matric = _matricCtrl.text.trim();
              NotesDb.instance.saveProfile(
                nickname: _nickname,
                bio: _bio,
                matric: _matric,
              );
            }      
            _editing = !_editing;    
        });  
    }
    Future<void> _loadProfile() async {
      final row = await NotesDb.instance.getProfile();
      if (row == null || !mounted) return;
      setState(() {
        _nickname = row['nickname'] as String;
        _bio = row['bio'] as String;
        _matric = row['matric'] as String;
        _nicknameCtrl.text = _nickname;
        _bioCtrl.text = _bio;
        _matricCtrl.text = _matric;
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
                        onPressed: _toggleEdit,          
                    ),        
                    IconButton(
                      // <- ADD
                      icon: const Icon(Icons.logout),
                      onPressed: () => FirebaseAuth.instance.signOut(),
                    ), // <- ADD
                ],      
            ),      
            body: SingleChildScrollView(        
                padding: const EdgeInsets.all(16),        
                child: Column(          
                    crossAxisAlignment: CrossAxisAlignment.stretch,          
                    children: [
                      GestureDetector(
                        onDoubleTap: () =>
                        setState(() => _ringIndex = (_ringIndex + 1) % 3),
                        child: CircleAvatar(
                          radius: 52,
                          backgroundColor: _ringColors[_ringIndex],   // the ring
                          child: CircleAvatar(
                            radius: 48,
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/Profile.jpg',
                                width: 96, // 48 radius * 2
                                height: 96,
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter, // Shifts the view up to catch the face
                              ),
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
                          TextField(                
                            controller: _matricCtrl,                
                            maxLines: 3,                
                            keyboardType: TextInputType.number,                
                            decoration: const InputDecoration(                  
                              labelText: 'Matric Number',                  
                              border: OutlineInputBorder(),                
                            ),              
                          ),              
                          const SizedBox(height: 12),              
                          ElevatedButton.icon(                
                            onPressed: _toggleEdit,                
                            icon: const Icon(Icons.save),                
                            label: const Text('Save'),              
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () {
                              setState(() {
                                _nickname = 'Guest Student';
                                _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
                                _matric = '2318165';
                                _nicknameCtrl.text = 'Guest Student';
                                _bioCtrl.text = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
                                _matricCtrl.text = '2318165';
                              });
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Reset'),
                          ),
                        ] else ...[              
                            Text(_nickname,                  
                                style: Theme.of(context).textTheme.headlineSmall,                  
                                textAlign: TextAlign.center),              
                            const SizedBox(height: 6),              
                            Text(_bio,                  
                                textAlign: TextAlign.center,                  
                                style: const TextStyle(color: Colors.black54)),
                            Text(_matric,                  
                                textAlign: TextAlign.center,                  
                                style: const TextStyle(color: Colors.black54)),
                            Text(FirebaseAuth.instance.currentUser?.email ?? ''),   // <- ADD                
                        ],
                        const SizedBox(height: 12),                  // <- ADD
                        GestureDetector(                             // <- ADD
                          onTap: () => setState(() {
                            _video.value.isPlaying
                            ? _video.pause()
                            : _video.play();
                          }),                                         // <- ADD
                          child: _videoReady
                          ? AspectRatio(
                            aspectRatio: _video.value.aspectRatio,
                            child: VideoPlayer(_video),
                          )
                          : const Text('Loading video...'),
                        ),                                           // <- ADD
                    ],        
                ),      
            ),    
        );   
    }
} 
        