import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_config.dart';
import 'data/rova_repository.dart';
import 'screens/shell_screen.dart';
import 'state/rova_controller.dart';
import 'state/rova_scope.dart';
import 'theme/rova_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MapboxOptions.setAccessToken(AppConfig.mapboxToken);

  if (AppConfig.hasSupabase) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
  }

  final controller = RovaController(repository: RovaRepository());
  await controller.initialize();

  runApp(RovaScope(controller: controller, child: const RovaApp()));
}

class RovaApp extends StatelessWidget {
  const RovaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ROVA',
      debugShowCheckedModeBanner: false,
      theme: RovaTheme.light,
      home: const _LoadingGate(),
    );
  }
}

class _LoadingGate extends StatelessWidget {
  const _LoadingGate();

  @override
  Widget build(BuildContext context) {
    final controller = RovaScope.of(context);
    if (controller.loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return const ShellScreen();
  }
}
