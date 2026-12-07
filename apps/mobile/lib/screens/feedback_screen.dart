import 'package:flutter/material.dart';

import '../state/rova_controller.dart';
import '../theme/rova_theme.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key, required this.controller});

  final RovaController controller;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _details = TextEditingController();
  String _type = 'incorrect_info';
  String? _locationId;
  bool _submitting = false;
  String? _message;

  RovaController get c => widget.controller;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Feedback and reports')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Help keep campus data accurate and useful.',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Reports are linked to your account when signed in and reviewed by campus admins.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Report type'),
                items: const [
                  DropdownMenuItem(value: 'incorrect_info', child: Text('Incorrect information')),
                  DropdownMenuItem(value: 'missing_place', child: Text('Missing place')),
                  DropdownMenuItem(value: 'accessibility', child: Text('Accessibility issue')),
                  DropdownMenuItem(value: 'safety', child: Text('Safety concern')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (value) => setState(() => _type = value ?? 'other'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _locationId,
                decoration: const InputDecoration(labelText: 'Related place (optional)'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('No specific place')),
                  ...c.allPlaces.map(
                    (place) => DropdownMenuItem<String?>(
                      value: place.id,
                      child: Text(place.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _locationId = value),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _details,
                minLines: 4,
                maxLines: 7,
                decoration: const InputDecoration(labelText: 'Details'),
              ),
              const SizedBox(height: 16),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _message!,
                    style: TextStyle(
                      color: _message!.startsWith('Submitted') ? RovaColors.success : RovaColors.coral,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Submit report'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    if (_details.text.trim().isEmpty) {
      setState(() => _message = 'Please describe the issue.');
      return;
    }
    setState(() {
      _submitting = true;
      _message = null;
    });
    try {
      await c.submitReport(
        type: _type,
        details: _details.text.trim(),
        locationId: _locationId,
      );
      _details.clear();
      setState(() => _message = 'Submitted. Thank you for improving ROVA.');
    } catch (e) {
      setState(() => _message = e.toString());
    } finally {
      setState(() => _submitting = false);
    }
  }
}
