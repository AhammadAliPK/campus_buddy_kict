import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/course.dart';

class EditCourseScreen extends StatefulWidget {
  final Course course;

  const EditCourseScreen({super.key, required this.course});

  @override
  State<EditCourseScreen> createState() => _EditCourseScreenState();
}

class _EditCourseScreenState extends State<EditCourseScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _dayCtrl;
  late final TextEditingController _creditCtrl;

  @override
  void initState() {
    super.initState();

    _codeCtrl = TextEditingController(text: widget.course.code);
    _nameCtrl = TextEditingController(text: widget.course.name);
    _dayCtrl = TextEditingController(text: widget.course.day);
    _creditCtrl = TextEditingController(
      text: widget.course.creditHours.toString(),
    );
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _dayCtrl.dispose();
    _creditCtrl.dispose();
    super.dispose();
  }

  void _saveCourse() {
    if (!_formKey.currentState!.validate()) return;

    final updatedCourse = widget.course.copyWith(
      code: _codeCtrl.text.trim().toUpperCase(),
      name: _nameCtrl.text.trim(),
      day: _dayCtrl.text.trim(),
      creditHours: num.parse(_creditCtrl.text.trim()),
    );

    Navigator.pop(context, updatedCourse);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Course')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _codeCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Course code',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final code = value?.trim() ?? '';

                  if (code.isEmpty) return 'Course code is required';

                  if (!RegExp(r'^[A-Z]{4}\s?\d{4}$').hasMatch(code)) {
                    return 'Enter 4 letters followed by 4 digits';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Course name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Course name is required'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dayCtrl,
                decoration: const InputDecoration(
                  labelText: 'Day',
                  hintText: 'e.g. Monday & Wednesday',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    (value?.trim().isEmpty ?? true) ? 'Day is required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _creditCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Credit hours',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final credits = num.tryParse(value?.trim() ?? '');

                  if (credits == null || credits <= 0) {
                    return 'Enter valid credit hours';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saveCourse,
                  icon: const Icon(Icons.save),
                  label: const Text('Save changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
