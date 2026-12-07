import 'package:flutter/material.dart';

import '../state/rova_scope.dart';
import 'navigation_screen.dart';
import 'hotspots_screen.dart';
import 'feedback_screen.dart';
import 'profile_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final controller = RovaScope.of(context);
    final pages = [
      NavigationScreen(controller: controller),
      HotspotsScreen(controller: controller),
      FeedbackScreen(controller: controller),
      ProfileScreen(controller: controller),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.navigation_rounded), label: 'Navigate'),
          NavigationDestination(icon: Icon(Icons.place_rounded), label: 'Hotspots'),
          NavigationDestination(icon: Icon(Icons.feedback_rounded), label: 'Feedback'),
          NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
