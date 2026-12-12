import 'package:flutter/material.dart';

import '../state/rova_controller.dart';
import '../state/rova_scope.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in or create account')),
      body: const _AuthForm(),
    );
  }
}

class _AuthForm extends StatefulWidget {
  const _AuthForm();

  @override
  State<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<_AuthForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _isSignUp = false;
  String? _message;

  RovaController get c => RovaScope.of(context);

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          _isSignUp
              ? 'Create your ROVA account'
              : 'Sign in to ROVA',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _email,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password'),
        ),
        if (_isSignUp) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Full name'),
          ),
        ],
        const SizedBox(height: 16),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _message!,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        FilledButton(
          onPressed: _submit,
          child: Text(_isSignUp ? 'Create account' : 'Sign in'),
        ),
        TextButton(
          onPressed: () => setState(() => _isSignUp = !_isSignUp),
          child: Text(_isSignUp ? 'Already have an account?' : 'Need an account?'),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    try {
      if (_isSignUp) {
        await c.signUp(_email.text.trim(), _password.text, _name.text.trim());
      } else {
        await c.signIn(_email.text.trim(), _password.text);
      }
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _message = e.toString());
    }
  }
}
