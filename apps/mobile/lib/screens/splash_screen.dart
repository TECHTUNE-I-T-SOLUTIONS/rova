import 'package:flutter/material.dart';

import '../screens/shell_screen.dart';
import '../state/rova_scope.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  Widget build(BuildContext context) {
    final controller = RovaScope.of(context);
    if (controller.loading) {
      return Scaffold(
        backgroundColor: Color(0xFF102A43),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/brand/logo.png', width: 96, height: 96),
              const SizedBox(height: 16),
              Text(
                'ROVA',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Find Your Way',
                style: TextStyle(
                  color: Color(0xFFB8C7D9),
                  fontSize: 14,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return const ShellScreen();
  }
}
