import 'package:flutter/material.dart'; 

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
    @override  
    void initState() {    
        super.initState();    
        _nicknameCtrl.text = _nickname;   // pre-fill from current state    
        _bioCtrl.text = _bio;
        _matricCtrl.text = _matric;
    }  
    @override  
    void dispose() {    
        _nicknameCtrl.dispose();    
        _bioCtrl.dispose();       
        _matricCtrl.dispose();
        super.dispose();  
    }  
    void _toggleEdit() {    
        setState(() {      
            if (_editing) {        // leaving edit mode: copy controller values into state        
                _nickname = _nicknameCtrl.text.trim();
                _nickname = _nickname.isEmpty ? 'Guest Student' : _nickname;        
                _bio = _bioCtrl.text.trim();      
                _matric = _matricCtrl.text.trim();
            }      
            _editing = !_editing;    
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
                        ],          
                    ],        
                ),      
            ),    
        );   
    }
} 
        