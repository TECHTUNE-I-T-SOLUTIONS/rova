import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../state/rova_controller.dart';
import '../theme/rova_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.controller});

  final RovaController controller;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _busy = false;
  String? _message;

  RovaController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    _name.text = c.user?.fullName ?? '';
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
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
                Text('Sign in for favorites, reviews, and reports.', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                TextField(controller: _email, decoration: const InputDecoration(labelText: 'Email')),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _busy ? null : _signIn,
                        child: const Text('Sign in'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : _signUp,
                        child: const Text('Create account'),
                      ),
                    ),
                  ],
                ),
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Text(_message!, style: const TextStyle(color: RovaColors.coral)),
                ],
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
                  onPressed: _busy ? null : _saveProfile,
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

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await c.signIn(_email.text.trim(), _password.text);
    } catch (e) {
      setState(() => _message = e.toString());
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _signUp() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await c.signUp(_email.text.trim(), _password.text, _name.text.trim());
      setState(() => _message = 'Account created. Check your email if confirmation is required.');
    } catch (e) {
      setState(() => _message = e.toString());
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _busy = true);
    await c.updateProfile(fullName: _name.text.trim());
    setState(() {
      _busy = false;
      _message = 'Profile saved.';
    });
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
