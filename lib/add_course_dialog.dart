import 'package:material_ui/material_ui.dart';
import 'package:campus_buddy_kict/models/course.dart';   // ← NEW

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
  int _creditHours = 3;   // ← NEW: the slider's current value


  String _day = 'Monday';                          // ← NEW: current choice
  static const _days = [                           // ← NEW: the options
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'
  ];

  

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  
  void _submit() {
  if (!_formKey.currentState!.validate()) return;
  final course = Course(
    _codeCtrl.text.trim().toUpperCase(),
    _nameCtrl.text.trim(),
    _creditHours,
    _day,
    Icons.auto_stories,
    'TBA',
    'TBA',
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
                  final normalised = t.replaceAll(' ', '');
                  if (widget.existingCodes
                      .any((c) => c.replaceAll(' ', '') == normalised)) {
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
                items: _days
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (v) => setState(() => _day = v!),
              ),

               const SizedBox(height: 8),           // ← NEW: a little air
              Row(                                 // ← NEW: label + slider + number
                children: [
                  const Text('Credit hours'),
                  Expanded(
                    child: Slider(
                      min: 1, max: 4, divisions: 3,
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
        FilledButton(
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }
}