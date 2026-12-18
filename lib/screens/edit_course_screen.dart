import 'package:flutter/material.dart';
import '../models/course.dart';
import '../services/reminder_times.dart';

class EditCourseScreen extends StatefulWidget {
  const EditCourseScreen({
    super.key,
    required this.course,
  });

  final Course course;

  @override
  State<EditCourseScreen> createState() => _EditCourseScreenState();
}

class _EditCourseScreenState extends State<EditCourseScreen> {
  final _form = GlobalKey<FormState>();

  late Course _course;

  @override
  void initState() {
    super.initState();
    _course = widget.course;
  }

  void _save() {
    if (!_form.currentState!.validate()) return;

    _form.currentState!.save();

    Navigator.pop(context, _course);
  }

  Widget _field(
    String label,
    String value,
    ValueChanged<String> save, {
    String? hint,
    String? Function(String)? validate,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        initialValue: value,
        decoration: InputDecoration(
          labelText: label,
          helperText: hint,
          border: const OutlineInputBorder(),
        ),
        validator: (input) {
          final text = input?.trim() ?? '';

          if (text.isEmpty) {
            return 'This field is required';
          }

          return validate?.call(text);
        },
        onSaved: (input) => save(input!.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Course'),
      ),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(
                'Course Code',
                _course.code,
                (v) => _course = _course.copyWith(
                  code: v.toUpperCase(),
                ),
              ),

              _field(
                'Course Name',
                _course.name,
                (v) => _course = _course.copyWith(
                  name: v,
                ),
              ),

              _field(
                'Credit Hours',
                '${_course.creditHours}',
                (v) => _course = _course.copyWith(
                  creditHours: int.parse(v),
                ),
                validate: (v) {
                  return (int.tryParse(v) ?? 0) > 0
                      ? null
                      : 'Enter a positive whole number';
                },
              ),

              _field(
                'Day',
                _course.day,
                (v) => _course = _course.copyWith(
                  day: v,
                ),
                hint: 'Monday or Tuesday & Thursday',
                validate: (v) {
                  final days = v.toLowerCase().split(
                    RegExp(r'&|,|\band\b'),
                  );

                  return days.every(
                    (d) => ReminderTimes.weekdays.containsKey(
                      d.trim(),
                    ),
                  )
                      ? null
                      : 'Enter full weekday names';
                },
              ),

              // Week 10: editable class time.
              _field(
                'Class time',
                _course.time,
                (v) => _course = _course.copyWith(
                  time: v,
                ),
                hint: '14:00 or 14:00 - 15:20',
                validate: (v) {
                  if (v == 'TBA') return null;

                  try {
                    ReminderTimes.startTime(v);
                    return null;
                  } on FormatException catch (e) {
                    return e.message;
                  }
                },
              ),

              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}