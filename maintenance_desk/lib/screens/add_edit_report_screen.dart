import 'package:flutter/material.dart';
import '../models/repair_report.dart';

class AddEditReportScreen extends StatefulWidget {
  final RepairReport? existingReport;

  const AddEditReportScreen({super.key, this.existingReport});

  @override
  State<AddEditReportScreen> createState() => _AddEditReportScreenState();
}

class _AddEditReportScreenState extends State<AddEditReportScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _itemController;
  late final TextEditingController _roomController;
  late final TextEditingController _dateController;
  late final TextEditingController _contactController;
  late String _status;

  bool get _isEditing => widget.existingReport != null;

  @override
  void initState() {
    super.initState();
    final r = widget.existingReport;
    final now = DateTime.now();
    final todayStr =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    _itemController = TextEditingController(text: r?.item ?? '');
    _roomController = TextEditingController(text: r?.room ?? '');
    _dateController = TextEditingController(text: r?.reportedOn ?? todayStr);
    _contactController = TextEditingController(text: r?.contact ?? '');
    _status = r?.status ?? 'Open';
  }

  @override
  void dispose() {
    _itemController.dispose();
    _roomController.dispose();
    _dateController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  String? _validateDate(String? value) {
    final text = value?.trim() ?? '';
    final pattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    if (text.length != 10 || !pattern.hasMatch(text)) {
      return 'Use yyyy-MM-dd format (e.g. 2026-12-01)';
    }
    if (DateTime.tryParse(text) == null) {
      return 'Enter a valid calendar date';
    }
    return null;
  }

  void _saveReport() {
    if (!_formKey.currentState!.validate()) return;

    final saved = RepairReport(
      id: widget.existingReport?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      item: _itemController.text.trim(),
      room: _roomController.text.trim(),
      reportedOn: _dateController.text.trim(),
      status: _status,
      contact: _contactController.text.trim(),
    );

    Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Report' : 'Add Report'),
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _itemController,
              decoration: const InputDecoration(
                labelText: 'Item',
                hintText: 'e.g. Water heater',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Item description is required'
                  : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _roomController,
              decoration: const InputDecoration(
                labelText: 'Room',
                hintText: 'e.g. Mahallah Ali 3-12',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Room or common area is required'
                  : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _dateController,
              decoration: const InputDecoration(
                labelText: 'Reported On (yyyy-MM-dd)',
                hintText: '2026-12-01',
                border: OutlineInputBorder(),
              ),
              validator: _validateDate,
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _status,
              decoration: const InputDecoration(
                labelText: 'Status',
                border: OutlineInputBorder(),
              ),
              items: RepairReport.statusFlow
                  .map(
                    (s) => DropdownMenuItem(value: s, child: Text(s)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _status = value);
              },
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _contactController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Contact (Optional)',
                hintText: 'e.g. 013-4451189',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 28),

            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _saveReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF22252A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Save Report',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}