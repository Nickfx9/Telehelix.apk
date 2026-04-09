import 'package:flutter/material.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'auth.dart'; // Ensure AuthCard is exported here

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool showAuthCard = false;
  bool isSignUpMode = true;

  // Professional Medical Palette
  final Color navyDark = const Color(0xFF101D42);
  final Color electricBlue = const Color(0xFF00B4D8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: navyDark,
      body: Stack(
        children: [
          // 1. Top Angled Background (Electric Blue)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.45,
            child: Container(
              decoration: BoxDecoration(
                color: electricBlue,
                borderRadius: const BorderRadius.only(
                  bottomRight: Radius.circular(100),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 80),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Online Doctor",
                    style: TextStyle(
                      color: Color(0xFF101D42),
                      fontSize: 28,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Text(
                    "Consultation",
                    style: TextStyle(
                      color: Color(0xFF101D42),
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Animated Subtitle inside the blue area
                  DefaultTextStyle(
                    style: TextStyle(
                      fontSize: 16,
                      color: navyDark.withOpacity(0.7),
                      fontWeight: FontWeight.w600,
                    ),
                    child: AnimatedTextKit(
                      animatedTexts: [
                        TypewriterAnimatedText(
                          'Expert medical advice 24/7',
                          speed: const Duration(milliseconds: 100),
                        ),
                        TypewriterAnimatedText(
                          'Secure & Private channels',
                          speed: const Duration(milliseconds: 100),
                        ),
                        TypewriterAnimatedText(
                          'Direct Video Consultation',
                          speed: const Duration(milliseconds: 100),
                        ),
                        TypewriterAnimatedText(
                          'Instant Clinical Insights',
                          speed: const Duration(milliseconds: 100),
                        ),
                        TypewriterAnimatedText(
                          'Global Healthcare Network',
                          speed: const Duration(milliseconds: 100),
                        ),
                        TypewriterAnimatedText(
                          'Seamless Patient Records',
                          speed: const Duration(milliseconds: 100),
                        ),
                        TypewriterAnimatedText(
                          'AI-Driven Health Analytics',
                          speed: const Duration(milliseconds: 100),
                        ),
                      ],
                      repeatForever: true,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. Main Content & Illustrations
          if (!showAuthCard) ...[
            // Doctor/Phone Illustration Placement
            Positioned(
              bottom: 120,
              right: -30,
              child: Opacity(
                opacity: 0.9,
                child: Icon(
                  Icons.medical_services_outlined,
                  size: 300,
                  color: Colors.white.withOpacity(0.05),
                ),
              ),
            ),

            // Text Description (Left Side)
            Positioned(
              top: MediaQuery.of(context).size.height * 0.5,
              left: 30,
              child: SizedBox(
                width: 220,
                child: Text(
                  "Get your medication and advice delivered through professional expertise.",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 18,
                    height: 1.5,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ),

            // 3. Action Buttons
            Positioned(
              bottom: 40,
              left: 30,
              right: 30,
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          showAuthCard = true;
                          isSignUpMode = true;
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: electricBlue,
                        foregroundColor: navyDark,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        "Get Started",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        showAuthCard = true;
                        isSignUpMode = false;
                      });
                    },
                    child: const Text(
                      "Already have an account? Sign In",
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // 4. Floating Auth Card Integration
          if (showAuthCard)
            Container(
              color: Colors.black54, // Dim background
              child: Center(
                child: AuthCard(
                  isSignUp: isSignUpMode,
                  onClose: () {
                    setState(() {
                      showAuthCard = false;
                    });
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
