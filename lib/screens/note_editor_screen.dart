import 'package:flutter/material.dart'; 
import 'package:campus_buddy_kict/models/note.dart'; 
import 'package:campus_buddy_kict/services/notes_db.dart'; 

class NoteEditorScreen extends StatefulWidget {  
  const NoteEditorScreen({super.key, this.note});  
  final Note? note;                       
  
  @override  
  State<NoteEditorScreen> createState() => _NoteEditorScreenState(); 
} 

class _NoteEditorScreenState extends State<NoteEditorScreen> {  
  late final _titleCtrl =      
    TextEditingController(text: widget.note?.title ?? '');  
  late final _bodyCtrl =      
    TextEditingController(text: widget.note?.body ?? '');  
  final _formKey = GlobalKey<FormState>();  
  
  @override  
  void dispose() {   
    _titleCtrl.dispose();    
    _bodyCtrl.dispose();    
    super.dispose();  
  }

    Future<void> _save() async {                      
      if (!_formKey.currentState!.validate()) return;    
      final note = Note(      
        id: widget.note?.id,      
        title: _titleCtrl.text.trim(),      
        body: _bodyCtrl.text.trim(),      
        updatedAt: DateTime.now(),    
      );    
      if (widget.note == null) {      
        await NotesDb.instance.insert(note);    
        } else {      
          await NotesDb.instance.update(note);    
          }    
          if (mounted) Navigator.pop(context, true);  
        }            


  @override  
   Widget build(BuildContext context) {    
    return Scaffold(      
      appBar: AppBar(        
        title: Text(widget.note == null ? 'New note' : 'Edit note'),        
        actions: [          
          IconButton(icon: const Icon(Icons.save), onPressed: _save),        
        ],      
      ),
       body: Form(        
        key: _formKey,        
        child: ListView(          
          padding: const EdgeInsets.all(16),          
          children: [            
            TextFormField(              
              controller: _titleCtrl,              
              decoration: const InputDecoration(labelText: 'Title'),              
              validator: (v) =>                  
                (v?.trim().isEmpty ?? true) ? 'Title required' : null,            
              ),            
              const SizedBox(height: 12),
               TextFormField(                          
                controller: _bodyCtrl,              
                maxLines: 10,              
                keyboardType: TextInputType.multiline,              
                decoration: const InputDecoration(                  
                  labelText: 'Note', border: OutlineInputBorder()
                ),            ),
            ],       
          ),     
        ),    
      );  
    }
}