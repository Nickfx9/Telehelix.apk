// lib/screens/home_screen.dart
import 'dart:ui'; // Required for ImageFilter
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:afya_connect/features/symptom_checker.dart';
import 'package:afya_connect/features/e_prescription.dart';
import 'package:afya_connect/screens/order_medicine_screen.dart';
import 'package:afya_connect/screens/book_ambulance_screen.dart';
import 'my_appointments_screen.dart';
import 'appointment_screen.dart';
import 'chats_tab.dart';
import 'consult_doctor_screen.dart';
import 'book_therapist_screen.dart';

// --- NEW IMPORTS: SECURE COMPONENTS ---
import '../widgets/notification_drawer.dart';
import '../widgets/logout_button.dart';

// Brand Colors
const Color kMedicalPurple = Color(0xFF635BFF);
const Color kMedicalIndigo = Color(0xFF4F46E5);
const Color kMedicalBlue = Color(0xFF1E88E5);
const Color kMedicalGreen = Color(0xFF2E7D32);
const Color kMedicalRed = Color(0xFFC62828);
const Color kLightBg = Color(0xFFF6F9FC);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  String _userName = "User";

  // Create a GlobalKey to open the drawer from the AppBar
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString('user_name');
    if (savedName != null && savedName.isNotEmpty) {
      setState(() {
        _userName = savedName;
      });
    }
  }

  void _onNavTap(int idx) {
    setState(() {
      _selectedIndex = idx;
    });
  }

  String _getUserGreeting() {
    return "Hi, $_userName";
  }

  List<Map<String, dynamic>> _getQuickActions(BuildContext context) {
    return [
      {
        'title': "Consult Doctor",
        'icon': Icons.medical_services_outlined,
        'color': kMedicalPurple,
        'route': () => const ConsultDoctorScreen(),
      },
      {
        'title': "Order Medicine",
        'icon': Icons.local_pharmacy_outlined,
        'color': kMedicalBlue,
        'route': () => const OrderMedicineScreen(),
      },
      {
        'title': "Book Appointment",
        'icon': Icons.calendar_month_outlined,
        'color': kMedicalGreen,
        'route': () => const AppointmentScreen(),
      },
      {
        'title': "Book Ambulance",
        'icon': Icons.emergency_outlined,
        'color': kMedicalRed,
        'route': () => const BookAmbulanceScreen(),
      },
    ];
  }

  List<Map<String, dynamic>> _getShortcuts() {
    return [
      {
        'title': "AI Symptom Checker",
        'icon': Icons.psychology_outlined,
        'color': Colors.purple,
        'route': () => const SymptomCheckerScreen(),
      },
      {
        'title': "Book Therapist",
        'icon': Icons.spa_outlined,
        'color': Colors.teal,
        'route': () => const BookTherapistScreen(),
      },
      {'title': "Labs", 'icon': Icons.biotech_outlined, 'color': Colors.indigo},
      {
        'title': "Health Records",
        'icon': Icons.folder_shared_outlined,
        'color': Colors.blueGrey,
      },
    ];
  }

  Widget _homeContent() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CustomPaint(
                painter: HeroCurvePainter(),
                child: Container(
                  height: 240,
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 40,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        child: Text(
                          _getUserGreeting(),
                          key: ValueKey(_userName),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "How are you feeling today?",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                bottom: -40,
                left: 20,
                right: 20,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          const Text(
                            "Talk to a Doctor Now",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            "Available 24/7 • Average wait 5 minutes",
                            style: TextStyle(
                              color: Colors.black54,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: kMedicalPurple,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                elevation: 0,
                              ),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ConsultDoctorScreen(),
                                ),
                              ),
                              child: const Text(
                                "Start Consultation",
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 70),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white,
                  kMedicalPurple.withOpacity(0.02),
                  kLightBg,
                ],
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Quick Actions",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.1,
                  ),
                  itemCount: 4,
                  itemBuilder: (context, index) {
                    final action = _getQuickActions(context)[index];
                    return QuickActionCard(
                      title: action['title'],
                      icon: action['icon'],
                      color: action['color'],
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => action['route']()),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            color: kLightBg,
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "More Services",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {},
                        child: const Text(
                          "Learn More →",
                          style: TextStyle(color: kMedicalBlue),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 115,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: _getShortcuts().length,
                    separatorBuilder: (_, __) => const SizedBox(width: 16),
                    itemBuilder: (context, i) {
                      final item = _getShortcuts()[i];
                      return ShortcutCircleCard(
                        title: item['title'],
                        icon: item['icon'],
                        color: item['color'],
                        onTap: item.containsKey('route')
                            ? () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => item['route'](),
                                ),
                              )
                            : null,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 140,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    children: [
                      PromoFeatureCard(
                        title: "Preventative Care",
                        subtitle: "Wellness plans & screenings",
                        color: Colors.blue.shade50,
                        iconColor: kMedicalBlue,
                        icon: Icons.shield_outlined,
                      ),
                      const SizedBox(width: 16),
                      PromoFeatureCard(
                        title: "Specialty Consults",
                        subtitle: "Find a specialist doctor",
                        color: Colors.orange.shade50,
                        iconColor: Colors.orange,
                        icon: Icons.medical_information_outlined,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _homeContent(),
      const MyAppointmentsScreen(),
      const ChatsTab(),
      const Center(child: Text("Wellness Content")),
    ];

    return Scaffold(
      key: _scaffoldKey, // 1. Added Key for Drawer Control
      backgroundColor: Colors.white,
      // 2. Added the Sliding Drawer for Notifications
      endDrawer: const NotificationDrawer(),

      // 3. Added AppBar to hold the Bell and Logout buttons
      appBar: _selectedIndex == 0
          ? AppBar(
              backgroundColor: kMedicalPurple,
              elevation: 0,
              automaticallyImplyLeading: false,
              actions: [
                // THE NOTIFICATION BELL
                IconButton(
                  icon: const Icon(
                    Icons.notifications_active_outlined,
                    color: Colors.white,
                  ),
                  onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
                ),
                // THE SECURE LOGOUT
                const LogoutButton(),
                const SizedBox(width: 8),
              ],
            )
          : null,

      body: pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onNavTap,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: kMedicalPurple,
        unselectedItemColor: Colors.blueGrey.shade300,
        backgroundColor: Colors.white,
        elevation: 20,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: "Home"),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month),
            label: "Appointments",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble), label: "Chat"),
          BottomNavigationBarItem(
            icon: Icon(Icons.self_improvement),
            label: "Wellness",
          ),
        ],
      ),
    );
  }
}

// --- KEEP ALL YOUR CUSTOM UI COMPONENTS EXACTLY AS THEY WERE ---
class HeroCurvePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [kMedicalPurple, kMedicalIndigo],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path();
    path.lineTo(0, size.height - 60);
    path.quadraticBezierTo(
      size.width / 2,
      size.height,
      size.width,
      size.height - 60,
    );
    path.lineTo(size.width, 0);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class QuickActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const QuickActionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withOpacity(0.12), color.withOpacity(0.04)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShortcutCircleCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const ShortcutCircleCard({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 85,
        child: Column(
          children: [
            Container(
              height: 64,
              width: 64,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Colors.black54,
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}

class PromoFeatureCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color color;
  final Color iconColor;
  final IconData icon;

  const PromoFeatureCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.iconColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: iconColor.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: iconColor.withOpacity(0.8),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
        ],
      ),
    );
  }
}
