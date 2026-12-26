import 'package:flutter/material.dart';
import '../widgets/status_badge.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Widget _buildStatusGuideRow(String status, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Align(
              alignment: Alignment.centerLeft,
              child: StatusBadge(status: status),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              description,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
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
        title: const Text('About'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // App Title Card
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF9E9E9E)),
            ),
            child: const Column(
              children: [
                Icon(Icons.build_outlined, size: 48, color: Colors.black87),
                SizedBox(height: 12),
                Text(
                  'Maintenance Desk',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4),
                Text(
                  'CSCI 4311 Mobile\nApplication Development',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: Colors.black87),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Description Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF9E9E9E)),
            ),
            child: const Text(
              'Report broken fans, leaking taps, and dead lights and track repair status.',
              style: TextStyle(fontSize: 15, height: 1.4),
            ),
          ),
          const SizedBox(height: 14),

          // Version & Storage Card
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF9E9E9E)),
            ),
            child: const Column(
              children: [
                ListTile(
                  title: Text('Version'),
                  trailing: Text(
                    '1.0',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                ),
                Divider(height: 1),
                ListTile(
                  title: Text('Storage'),
                  trailing: Text(
                    'Local Device',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Repair Status Guide Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF9E9E9E)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Status Guide',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _buildStatusGuideRow('Open', 'Reported and waiting for action.'),
                _buildStatusGuideRow(
                    'In progress', 'Maintenance team is working on the fix.'),
                _buildStatusGuideRow('Done', 'Repair completed and closed.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}