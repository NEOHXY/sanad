import 'package:flutter/material.dart';

import '../../ui/theme.dart';
import '../../ui/widgets.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (_name.text.trim().isEmpty) return;
    await StoreScope.read(context).saveProfile(_name.text, _phone.text);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(color: K.accent, borderRadius: K.r16),
                child: const Icon(Icons.volunteer_activism, color: Colors.white, size: 30),
              ),
            ),
            const SizedBox(height: 24),
            Text('Sanad', style: t.headlineSmall?.copyWith(fontSize: 32)),
            const SizedBox(height: 6),
            Text('Neighbours helping neighbours in a crisis.', style: t.bodyLarge?.copyWith(color: K.inkSoft)),
            const SizedBox(height: 40),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Your name'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone (optional)',
                helperText: 'Only shared with people you help, or who help you.',
                helperMaxLines: 2,
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(onPressed: _name.text.trim().isEmpty ? null : _go, child: const Text('Continue')),
          ],
        ),
      ),
    );
  }
}
