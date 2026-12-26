import 'package:flutter/material.dart';
import 'models/repair_report.dart';
import 'screens/about_screen.dart';
import 'screens/add_edit_report_screen.dart';
import 'screens/report_detail_screen.dart';
import 'screens/reports_list_screen.dart';

void main() {
  runApp(const MaintenanceDeskApp());
}

class MaintenanceDeskApp extends StatelessWidget {
  const MaintenanceDeskApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Maintenance Desk',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFAFAFA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0,
        ),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF22252A)),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentTab = 0;

  // Milestone 1: in-memory dummy data.
  // Milestone 2: load/save this list using shared_preferences.
  final List<RepairReport> _reports = List.of(initialDummyReports);

  Future<void> _openAddReport() async {
    final created = await Navigator.push<RepairReport>(
      context,
      MaterialPageRoute(builder: (_) => const AddEditReportScreen()),
    );

    if (created != null) {
      setState(() => _reports.add(created));
    }
  }

  void _openReportDetail(RepairReport report) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReportDetailScreen(
          report: report,
          onUpdate: _updateReport,
          onDelete: _deleteReport,
        ),
      ),
    );
  }

  void _updateReport(RepairReport updated) {
    setState(() {
      final index = _reports.indexWhere((r) => r.id == updated.id);
      if (index != -1) {
        _reports[index] = updated;
      }
    });
  }

  void _deleteReport(String id) {
    setState(() {
      _reports.removeWhere((r) => r.id == id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      ReportsListScreen(
        reports: _reports,
        onTapReport: _openReportDetail,
        onAddTap: _openAddReport,
      ),
      const AboutScreen(),
    ];

    return Scaffold(
      body: screens[_currentTab],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentTab,
        selectedItemColor: Colors.black87,
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        onTap: (index) => setState(() => _currentTab = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'Reports',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.info_outline),
            activeIcon: Icon(Icons.info),
            label: 'About',
          ),
        ],
      ),
    );
  }
}
