import 'package:flutter/material.dart';                         // import the material design package for Flutter such as widgets, themes, and other UI components
import 'package:video_player/video_player.dart';                // so this file knows VideoPlayerController and VideoPlayer
import 'package:campus_buddy_kict/services/notes_db.dart';      // so this screen can save and load the profile
import 'package:firebase_auth/firebase_auth.dart';              // so this screen knows FirebaseAuth

class ProfileScreen extends StatefulWidget {    // define a stateful widget called ProfileScreen since the profile information can be edited and needs to maintain state
  const ProfileScreen({super.key});   //super.key is used to pass the key to the parent class constructor, if not provided, the widget will not have a unique identity in the widget tree which can lead to unexpected behavior when rebuilding the widget tree.

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();     // this means that the state of the ProfileScreen widget will be managed by the _ProfileScreenState class, which is defined below. The createState method is called when the widget is inserted into the widget tree such as when the ProfileScreen is first created or when it is rebuilt due to a change in its parent widget
}

class _ProfileScreenState extends State<ProfileScreen> {    // define the state class for the ProfileScreen widget. This class will hold the mutable state of the widget and will be responsible for building the UI based on that state.
  String _nickname = 'Guest Student';   // _nickname is a private variable, it means that it can only be accessed within the _ProfileScreenState class. So when the user edits their nickname, the new value will be stored in this variable and used to update the UI when the widget is rebuilt. The initial value of _nickname is "Guest Student", the default value displayed when the profile screen is first loaded.
  String _bio =
      'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
  String _matric = '2317327';
  // private variables are used so that only the _ProfileScreenState class can access and modify them, preventing other parts of the code from accidentally changing the state of the profile screen. This helps to ensure that the state of the profile screen is consistent and predictable, and that changes to the state are made in a controlled manner.
  final _nicknameCtrl = TextEditingController();    // create a TextEditingController for the nickname text field. This controller will be used to read the current value of the text field and to update the text field when the user edits their nickname.
  final _bioCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  bool _editing = false;    // a boolean variable to track whether the user is currently editing their profile information. When _editing is true, the text fields will be displayed and the user can edit their information. When _editing is false, the text fields will be hidden and the user's information will be displayed in read-only mode.\
  late final VideoPlayerController _video;   // the video's remote control (play, pause, size). late = it's created later in initState
  bool _videoReady = false;                  // false until the video has loaded. Decides between "Loading video..." and the real video
  int _ringIndex = 0;                                 // which colour is showing (starts at 0 = teal)
  final _ringColors = [Colors.teal, Colors.amber, Colors.purple]; // the 3 ring colours

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = _nickname;
    _bioCtrl.text = _bio;
    _matricCtrl.text = _matric;
    _video = VideoPlayerController.networkUrl(Uri.parse(                    // create the controller for an online video. Uri.parse turns the text link into a web address
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4', // the sample bee video
    ));
    _video.initialize().then((_) {                                          // start loading the video. .then = when it's ready, run the lines below
      setState(() => _videoReady = true);                                   // mark it ready and redraw, so the "Loading video..." text is swapped for the video
      _video.play();                                                        // start playing automatically
    });
    _loadProfile();                                             // load the saved profile when the screen starts
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _bioCtrl.dispose();
    _matricCtrl.dispose();
    _video.dispose();   // shut down the video player when leaving the screen. Without this it keeps using memory and the sound may keep playing
    super.dispose();
  } 

  Future<void> _loadProfile() async {                           // reads the saved profile from the database
    final row = await NotesDb.instance.loadProfile();           // get the saved row (or null)
    if (row == null || !mounted) return;                        // nothing saved, or the screen is closed → keep the defaults
    setState(() {                                               // redraw with the saved values
      _nickname = row['nickname'] as String;                    // put back the nickname
      _bio = row['bio'] as String;                              // put back the bio
      _matric = row['matric'] as String;                        // put back the matric number
      _nicknameCtrl.text = _nickname;                           // fill the edit box too, or it would show the old default
      _bioCtrl.text = _bio;                                     // same for the bio box
      _matricCtrl.text = _matric;                               // same for the matric box
    });
  }
  void _toggleEdit() {    // define a method called _toggleEdit, which is called when the user taps the edit button in the app bar. This method toggles the value of _editing between true and false, and updates the UI accordingly.
    setState(() {   //set the state of the widget to trigger a rebuild of the UI, according to the new value of _editing. This is necessary because the UI needs to be updated to reflect the new state of the widget, such as showing or hiding the text fields based on whether the user is editing their profile information or not.
      if (_editing) {
        // if the user is currently editing their profile information, save the changes to the private variables and update the text fields accordingly
        final nick = _nicknameCtrl.text.trim();   //trim used to remove any leading or trailing whitespace from the nickname text field, so that the nickname is stored in a consistent format without any extra spaces. This helps to ensure that the nickname is displayed correctly in the UI
        _nickname = nick.isEmpty ? 'Guest Student' : nick;    //if the user has entered an empty nickname, set the value of _nickname to "Guest Student" instead of an empty string
        _nicknameCtrl.text = _nickname;   // update the text field to reflect the new value of _nickname
        _bio = _bioCtrl.text.trim();
        _matric = _matricCtrl.text.trim();
        NotesDb.instance.saveProfile(_nickname, _bio, _matric); // also write it to the database, so it survives a restart
      }
      _editing = !_editing;   //If the user taps the edit button while they are currently editing their profile information, the value of _editing will be set to false, and the text fields will be hidden and the user's information will be displayed in read-only mode. Same can be said the other way around
    });
  }

  @override
  Widget build(BuildContext context) {    //build method called whenever the state of the widget changes, such as when the widget is first built or when the user edits their profile information. This method is responsible for building the UI of the profile screen based on the current state of the widget.
    return Scaffold(    //scaffold widget is basically the basic structure of the profile screen, providing the framework for the app bar, body, and other UI components
      appBar: AppBar(   //app bar widget is the top bar of the profile screen
        title: const Text('My Profile'),
        actions: [
          IconButton(   //icon button widget is the edit button in the app bar, which allows the user to toggle between editing and viewing their profile information
            icon: Icon(_editing ? Icons.check : Icons.edit),    //if the user is currently editing their profile information, show a check icon to indicate that they can save their changes. If the user is not currently editing their profile information, show an edit icon to indicate that they can edit their information
            onPressed: _toggleEdit,   //when the user taps the edit button, call the _toggleEdit method to toggle the value of _editing, then the UI will be updated accordingly to show or hide the text fields based on whether the user is editing their profile information or not 
          ),
          IconButton(                                           // the sign-out button
            icon: const Icon(Icons.logout),                     // a door with an arrow
            onPressed: () => FirebaseAuth.instance.signOut(),   // sign out. No navigation: the AuthGate goes back to the sign-in screen
          ),
        ],
      ),
      body: SingleChildScrollView(    //SingleChildScrollView widget is used to make the profile screen scrollable, so that the user can view all of their profile information even if it doesn't fit on the screen. This is especially useful for users with smaller screens or for users who have a lot of profile information to display
        padding: const EdgeInsets.all(16),    //padding widget is used to add some space around the content of a screen, higher padding value means more space around the content
        child: Column(    //Column widget is used to arrange the profile information vertically, it is defined as a child of the SingleChildScrollView widget, so that the user can scroll through the profile information if it doesn't fit on the screen
          crossAxisAlignment: CrossAxisAlignment.stretch,   //crossAxisAlignment property is used to stretch the children of the column to fill the available horizontal space, so that the profile information is displayed better and looks more visually appealing
          children: [   //children property is used to define the widgets that will be displayed in the column (vertical), which includes the profile picture, nickname, bio, and matric number, as well as the text fields for editing the profile information if the user is currently editing their profile information
            GestureDetector(                        // listens for a double-tap on everything inside it.
              onDoubleTap: () =>
                  setState(() => _ringIndex = (_ringIndex + 1) % 3),
                                                    // the next colour, and % 3 loops 0→1→2→0…
                                                    // WITHOUT % 3: crash on the 4th tap (no colour at position 3).
                                                    // WITHOUT setState: the number changes but the ring doesn't.
              child: CircleAvatar(                   // OUTER circle = the coloured ring
                radius: 52,                          // 4 px bigger than the photo → a 4 px ring shows
                backgroundColor: _ringColors[_ringIndex],   // the ring
                child: const CircleAvatar(           // INNER circle = the photo (const: never changes
                  radius: 48,
                  backgroundImage: NetworkImage('https://picsum.photos/200'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_editing) ...[    //if the user is currently editing their profile information, show the text fields for editing the nickname, bio, and matric number, as well as the save button and reset button
              TextField(
                controller: _nicknameCtrl,    //controller property is used to bind the text field to the _nicknameCtrl TextEditingController, so that the current value of the text field can be read and updated when the user edits their nickname
                decoration: const InputDecoration(    //decoration property is used to define the visual appearance of the text field, InputDecoration widget is used to define the label text, border, and prefix icon of the text field
                  labelText: 'Nickname',    //labelText property is used to define the text that will be displayed above the text field, indicating to the user what information they should enter in the text field
                  border: OutlineInputBorder(),   //border property is used to define the border of the text field, OutlineInputBorder widget is used to create a rectangular border around the text field
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 12),   //SizedBox widget is used to add some space between the text fields, higher height value means more space between the text fields
              TextField(
                controller: _bioCtrl,
                maxLines: 3,    //maxLines property is used to define the maximum number of lines that the text field can display, so that the user can enter a longer bio without the text field expanding too much and taking up too much space on the screen
                keyboardType: TextInputType.multiline,    //keyboardType property is used to define the type of keyboard that will be displayed when the user taps on the text field, TextInputType.multiline is used to allow the user to enter multiple lines of text in the bio text field
                decoration: const InputDecoration(
                  labelText: 'Bio',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _matricCtrl,
                keyboardType: TextInputType.number,   //TextInputType.number is used to allow the user to enter only numeric values in the matric number text field
                decoration: const InputDecoration(
                  labelText: 'Matric number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(    //ElevatedButton.icon widget is used to create a button with an icon and a label, which allows the user to save their changes to their profile information
                onPressed: _toggleEdit,   //when the user taps the save button, call the _toggleEdit method to save the changes to the private variables and update the text fields accordingly, then toggle the value of _editing to false so that the text fields are hidden and the user's information is displayed in read-only mode
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),
              TextButton(   //TextButton widget will display a button with text only
                onPressed: () {
                  setState(() {   //when the user taps the reset button, call the setState method to reset the private variables to their default values and update the text fields accordingly, then toggle the value of _editing to false so that the text fields are hidden and the user's information is displayed in read-only mode
                    _nickname = 'Guest Student';
                    _bio = 'Kuliyyah of ICT · Year 2 · Loves nasi ayam and clean code.';
                    _nicknameCtrl.text = _nickname;   //update the text field to reflect the new value of _nickname
                    _bioCtrl.text = _bio;
                    _matric = '2317327';
                    _matricCtrl.text = _matric;
                    });
                },
                child: const Text('Reset'),   //this will display the text "Reset" on the button, indicating to the user that they can reset their profile information to the default values by tapping the button
              ),
            ] else ...[   //if the user is not currently editing their profile information, show the user's information in read-only mode
              Text(_nickname,
                  style: Theme.of(context).textTheme.headlineSmall,   //Theme.of(context).textTheme.headlineSmall means that the text will be displayed using the headlineSmall text style defined in the current theme of the app, which is typically used for displaying headings or titles
                  textAlign: TextAlign.center),
              Text(FirebaseAuth.instance.currentUser?.email ?? ''), // the signed-in email. ?. = only if there is a user. ?? '' = otherwise show nothing
              const SizedBox(height: 6),
              Text(_bio,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54)),   //TextStyle widget is used to define the visual appearance of the text, color property is used to define the color of the text
              const SizedBox(height: 4),
              Text(_matric,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ],
            const SizedBox(height: 12),                                    // a 12-pixel gap 
            GestureDetector(                                               // makes the video tappable, because a video has no onTap by itself
              onTap: () => setState(() {                                   // when tapped, redraw the screen after…
                _video.value.isPlaying ? _video.pause() : _video.play();   // …pausing if it's playing, or playing if it's paused
              }),
              child: _videoReady                                           // has the video finished loading?
                  ? AspectRatio(                                           // yes → show it in a box with the video's real shape
                      aspectRatio: _video.value.aspectRatio,               // the video's width ÷ height, so it isn't stretched
                      child: VideoPlayer(_video),                          // the widget that actually draws the video
                    )
                  : const Text('Loading video...'),                        // not finished loading → show this text until it's ready
            ),
          ],
        ),
      ),
    );
  }
}