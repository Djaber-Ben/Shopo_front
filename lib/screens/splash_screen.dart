import 'package:flutter/material.dart';
import 'dart:async';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Navigate to home screen after 5 seconds
    Timer(const Duration(seconds: 5), () {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Bottom decorative overlapping circles
          Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: MediaQuery.of(context).size.width,
              height: 400,
              child: CustomPaint(painter: OverlappingCirclesPainter()),
            ),
          ),
          // SHOPO text in center
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // The Logo
                Image.asset(
                  'assets/images/logo.png',
                  width: 120, // adjust size as needed
                  height: 120,
                ),
                const SizedBox(height: 20),

                // SHOPO Text
                Text(
                  'SHOPO',
                  style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: const Color.fromARGB(255, 255, 116, 2),
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class OverlappingCirclesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFEFD9B4)
          .withOpacity(0.6) // Semi-transparent beige
      ..style = PaintingStyle.fill;

    // Circle radius
    final radius = size.width * 0.4;

    // Left circle center
    final leftCircleX = size.width * 0.3;
    final leftCircleY = size.height * 0.85;

    // Right circle center
    final rightCircleX = size.width * 0.7;
    final rightCircleY = size.height * 0.85;

    // Draw left circle
    canvas.drawCircle(Offset(leftCircleX, leftCircleY), radius, paint);

    // Draw right circle (overlapping creates darker shade in middle)
    canvas.drawCircle(Offset(rightCircleX, rightCircleY), radius, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
