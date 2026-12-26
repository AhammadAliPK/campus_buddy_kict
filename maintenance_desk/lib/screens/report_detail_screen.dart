import 'package:flutter/material.dart';
import '../models/repair_report.dart';
import '../widgets/status_badge.dart';
import 'add_edit_report_screen.dart';

class ReportDetailScreen extends StatefulWidget {
  final RepairReport report;
  final ValueChanged<RepairReport> onUpdate;
  final ValueChanged<String> onDelete;

  const ReportDetailScreen({
    super.key,
    required this.report,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  late RepairReport _report;

  @override
  void initState() {
    super.initState();
    _report = widget.report;
  }

  Future<void> _openEditForm() async {
    final updated = await Navigator.push<RepairReport>(
      context,
      MaterialPageRoute(
        builder: (_) => AddEditReportScreen(existingReport: _report),
      ),
    );

    if (updated != null) {
      setState(() => _report = updated);
      widget.onUpdate(updated);
    }
  }

  Future<void> _confirmAdvanceStatus() async {
    if (!_report.canAdvance) return;
    final next = _report.nextStatus;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Advance Status'),
        content: Text(
          'Move "${_report.item}" from ${_report.status} to $next?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final updated = _report.copyWith(status: next);
      setState(() => _report = updated);
      widget.onUpdate(updated);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Report'),
        content: Text('Delete "${_report.item}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      widget.onDelete(_report.id);
      Navigator.pop(context);
    }
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 15, color: Colors.grey.shade700),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value.isEmpty ? '—' : value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Details'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Edit report',
            icon: const Icon(Icons.edit_outlined),
            onPressed: _openEditForm,
          ),
          IconButton(
            tooltip: 'Delete report',
            icon: const Icon(Icons.delete_outline),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Text(
              _report.item,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            StatusBadge(status: _report.status, large: true),
            const SizedBox(height: 28),

            // Details Card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBDBDBD)),
              ),
              child: Column(
                children: [
                  _buildDetailRow('Room', _report.room),
                  const Divider(height: 1),
                  _buildDetailRow('Reported On', _report.reportedOn),
                  const Divider(height: 1),
                  _buildDetailRow('Contact', _report.contact),
                  const Divider(height: 1),
                  _buildDetailRow('Status', _report.status),
                ],
              ),
            ),

            const Spacer(),

            // Advance Status Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _report.canAdvance ? _confirmAdvanceStatus : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF333333),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  _report.canAdvance
                      ? 'Advance status'
                      : 'Completed (Done)',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Delete Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: _confirmDelete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.black87,
                  side: const BorderSide(color: Color(0xFF888888)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Delete report',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}