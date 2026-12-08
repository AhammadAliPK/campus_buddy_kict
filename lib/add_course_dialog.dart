import 'package:campus_buddy_kict/models/course.dart';
import 'package:flutter/material.dart';

class AddCourseDialog extends StatefulWidget {
  final List<String> existingCodes;
  const AddCourseDialog({super.key, required this.existingCodes});

  @override
  State<AddCourseDialog> createState() => _AddCourseDialogState();
}

class _AddCourseDialogState extends State<AddCourseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _venueCtrl = TextEditingController();
  final _lecturerCtrl = TextEditingController();
  static const _dayOptions = {
    'Mon - Wed': ['Monday', 'Wednesday'],
    'Tue - Thu': ['Tuesday', 'Thursday'],
    'Fri': ['Friday'],
  };
  static const _times = [
    '8:30 AM - 10:00 AM',
    '10:00 AM - 11:30 AM',
    '11:30 AM - 1:00 PM',
    '2:00 PM - 3:30 PM',
    '3:30 PM - 5:00 PM',
  ];
  String _day = _dayOptions.keys.first;
  String _time = _times.first;
  int _creditHours = 3;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _venueCtrl.dispose();
    _lecturerCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final course = Course(
      _codeCtrl.text.trim().toUpperCase(),
      _nameCtrl.text.trim(),
      _creditHours,
      _dayOptions[_day]!,
      _time,
      _venueCtrl.text.trim(),
      _lecturerCtrl.text.trim(),
      Icons.auto_stories,
    );
    Navigator.pop(context, course);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add a course'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _codeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Code (e.g. CSCI 4311)',
                ),
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty) return 'Code is required';
                  if (!RegExp(r'^[A-Z]{4}\s?\d{4}$').hasMatch(t)) {
                    return 'Format: 4 letters + 4 digits';
                  }
                  final key = t.replaceAll(' ', '');
                  if (widget.existingCodes.any(
                    (c) => c.replaceAll(' ', '') == key,
                  )) {
                    return 'Already added';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Course name'),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Name is required' : null,
              ),
              DropdownButtonFormField<String>(
                initialValue: _day,
                decoration: const InputDecoration(labelText: 'Days'),
                items: _dayOptions.keys
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (v) => setState(() => _day = v!),
              ),
              DropdownButtonFormField<String>(
                initialValue: _time,
                decoration: const InputDecoration(labelText: 'Time'),
                items: _times
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setState(() => _time = v!),
              ),
              TextFormField(
                controller: _venueCtrl,
                decoration: const InputDecoration(labelText: 'Venue'),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Venue is required' : null,
              ),
              TextFormField(
                controller: _lecturerCtrl,
                decoration: const InputDecoration(labelText: 'Lecturer name'),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Lecturer is required' : null,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Credit hours'),
                  Expanded(
                    child: Slider(
                      min: 1,
                      max: 4,
                      divisions: 3,
                      label: '$_creditHours',
                      value: _creditHours.toDouble(),
                      onChanged: (v) =>
                          setState(() => _creditHours = v.round()),
                    ),
                  ),
                  Text('$_creditHours'),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }
}
