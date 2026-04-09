// lib/screens/wellness_tab.dart
import 'package:flutter/material.dart';

class WellnessTab extends StatelessWidget {
  const WellnessTab({super.key});

  final List<Map<String, String>> wellnessSections = const [
    {
      'title': 'Healthcare Education',
      'subtitle': 'Learn how to stay healthy and prevent illness',
      'image': 'assets/images/education.png',
    },
    {
      'title': 'Nutrition & Diet',
      'subtitle': 'Healthy meals and diet tips for all ages',
      'image': 'assets/images/nutrition.png',
    },
    {
      'title': 'Mental Health',
      'subtitle': 'Meditation, mindfulness, and counseling',
      'image': 'assets/images/mental_health.png',
    },
    {
      'title': 'Fitness & Activity',
      'subtitle': 'Workouts, yoga, and daily activity guides',
      'image': 'assets/images/fitness.png',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF00C6FB), Color(0xFF005BEA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Stack(
          children: [
            // Waves decoration
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: ClipPath(
                clipper: WaveClipper(),
                child: Container(
                  height: 120,
                  color: Colors.white.withOpacity(0.2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Wellness & Programs',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListView.separated(
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      itemCount: wellnessSections.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final section = wellnessSections[index];
                        return _WellnessCard(
                          title: section['title']!,
                          subtitle: section['subtitle']!,
                          imagePath: section['image']!,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WellnessCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String imagePath;

  const _WellnessCard({
    required this.title,
    required this.subtitle,
    required this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            colors: [Color(0xFF00C6FB), Color(0xFF005BEA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(imagePath, width: 60, height: 60, fit: BoxFit.cover),
          ),
          title: Text(title,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
          subtitle: Text(subtitle,
              style: const TextStyle(color: Colors.white70, fontSize: 14)),
          trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 20),
          onTap: () {
            debugPrint('$title tapped');
          },
        ),
      ),
    );
  }
}

// Wave clipper for ocean effect
class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 40);
    path.quadraticBezierTo(size.width / 4, size.height, size.width / 2, size.height - 40);
    path.quadraticBezierTo(3 / 4 * size.width, size.height - 80, size.width, size.height - 40);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
