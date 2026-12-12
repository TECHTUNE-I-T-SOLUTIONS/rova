import 'package:flutter/material.dart';

import 'auth_screen.dart';
import '../config/app_config.dart';
import '../state/rova_controller.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.controller});

  final RovaController controller;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();

  RovaController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    _name.text = c.user?.fullName ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Profile and preferences')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (c.user == null) ...[
                Text(
                  'Sign in for favorites, reviews, and reports.',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  'Open the sign-in screen to create an account or recover your password.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AuthScreen()),
                    );
                  },
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Go to sign in'),
                ),
              ] else ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(child: Icon(Icons.person_rounded)),
                  title: Text(c.user!.fullName ?? c.user!.id),
                  subtitle: Text(c.user!.role),
                ),
                TextField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Full name'),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _saveProfile,
                  child: const Text('Save profile'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: c.signOut,
                  child: const Text('Sign out'),
                ),
              ],
              const SizedBox(height: 24),
              Text('Preferences', style: Theme.of(context).textTheme.titleMedium),
              SwitchListTile(
                value: c.preferWalking,
                onChanged: c.setPreferWalking,
                title: const Text('Prefer walking routes'),
              ),
              SwitchListTile(
                value: c.accessibilityMode,
                onChanged: c.setAccessibilityMode,
                title: const Text('Accessibility-focused places'),
              ),
              SwitchListTile(
                value: c.themeMode == ThemeMode.dark,
                onChanged: (value) {
                  c.setThemeMode(value == true ? ThemeMode.dark : ThemeMode.light);
                },
                title: const Text('Dark mode'),
              ),
              const SizedBox(height: 8),
              Text(
                'Favorites: ${c.favoriteIds.length}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              Text('Configuration', style: Theme.of(context).textTheme.titleMedium),
              _ConfigRow(label: 'Mapbox', value: AppConfig.hasMapbox ? 'Configured' : 'Missing'),
              _ConfigRow(label: 'Supabase', value: AppConfig.hasSupabase ? 'Configured' : 'Missing'),
              _ConfigRow(label: 'Google Places', value: AppConfig.hasGooglePlaces ? 'Configured' : 'Missing'),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveProfile() async {
    await c.updateProfile(fullName: _name.text.trim());
  }
}

class _ConfigRow extends StatelessWidget {
  const _ConfigRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const Spacer(),
          Text(value, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
