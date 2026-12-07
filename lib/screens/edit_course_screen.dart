import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

class EditCourseScreen extends StatefulWidget {
  const EditCourseScreen({super.key, required this.course});
  final Course course;

  @override
  State<EditCourseScreen> createState() => _EditCourseScreenState();
}

class _EditCourseScreenState extends State<EditCourseScreen> {
  late final TextEditingController _codeCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _chCtrl;
  late final TextEditingController _dayCtrl;
  late final TextEditingController _timeCtrl;
  late final TextEditingController _venueCtrl;
  late final TextEditingController _instructorCtrl;

  @override
  void initState() {
    super.initState();
    _codeCtrl = TextEditingController(text: widget.course.code);
    _nameCtrl = TextEditingController(text: widget.course.name);
    _chCtrl = TextEditingController(text: widget.course.creditHours.toString());
    _dayCtrl = TextEditingController(text: widget.course.day);
    _timeCtrl = TextEditingController(text: widget.course.time);
    _venueCtrl = TextEditingController(text: widget.course.venue ?? '');
    _instructorCtrl = TextEditingController(text: widget.course.instructor ?? '');
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _chCtrl.dispose();
    _dayCtrl.dispose();
    _timeCtrl.dispose();
    _venueCtrl.dispose();
    _instructorCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final code = _codeCtrl.text.trim();
    final name = _nameCtrl.text.trim();
    final ch = int.tryParse(_chCtrl.text.trim()) ?? widget.course.creditHours;
    if (code.isEmpty || name.isEmpty) return;

    final updated = widget.course.copyWith(
      code: code,
      name: name,
      creditHours: ch,
      day: _dayCtrl.text.trim().isNotEmpty ? _dayCtrl.text.trim() : widget.course.day,
      time: _timeCtrl.text.trim().isNotEmpty ? _timeCtrl.text.trim() : widget.course.time,
      venue: _venueCtrl.text.trim().isEmpty ? null : _venueCtrl.text.trim(),
      instructor: _instructorCtrl.text.trim().isEmpty ? null : _instructorCtrl.text.trim(),
    );

    Navigator.pop(context, updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit ${widget.course.code}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _save,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _codeCtrl,
              decoration: const InputDecoration(
                labelText: 'Course code',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Course name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _chCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Credit hours',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _dayCtrl,
              decoration: const InputDecoration(
                labelText: 'Day',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _timeCtrl,
              decoration: const InputDecoration(
                labelText: 'Time',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _venueCtrl,
              decoration: const InputDecoration(
                labelText: 'Venue (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _instructorCtrl,
              decoration: const InputDecoration(
                labelText: 'Instructor (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Save changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}