
import 'package:material_ui/material_ui.dart';

class CampusMapScreen extends StatelessWidget {
  const CampusMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const turquoise = Color(0xFF009FA3);
    const darkTurquoise = Color(0xFF007C80);

    return Scaffold(
      backgroundColor: const Color(0xFFEAF9F8),
      appBar: AppBar(
        title: const Text('IIUM Campus Map'),
        backgroundColor: const Color(0xFFEAF9F8),
        foregroundColor: darkTurquoise,
        actions: [
          IconButton(
            tooltip: 'Reset zoom',
            icon: const Icon(Icons.center_focus_strong_rounded),
            onPressed: () {
              // The InteractiveViewer can be reset by reopening
              // this screen.
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const CampusMapScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.touch_app_rounded,
                    color: turquoise,
                    size: 25,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Pinch to zoom in and out. Drag to explore the campus map.',
                      style: TextStyle(
                        color: darkTurquoise,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 5.0,
              boundaryMargin: const EdgeInsets.all(50),
              child: Image.asset(
                'assets/campus_map.jpg',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Text(
                      'Unable to load campus map. '
                      'Please check the asset path.',
                    ),
                  );
                },
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'International Islamic University Malaysia · Gombak',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: darkTurquoise,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
