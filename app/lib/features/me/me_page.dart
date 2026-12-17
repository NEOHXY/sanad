import 'package:flutter/material.dart';

import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'ai_card.dart';

class MePage extends StatelessWidget {
  const MePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final me = store.me!;
    final offer = store.myOffer;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        // Clear of the status bar on top and the floating nav bar below.
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 8, 16, 120),
        children: [
          const Headline('Me'),
          KCard(
            onTap: () => _editProfile(context),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: K.accentSoft,
                  child: Text(
                    me.name.isEmpty ? '?' : me.name[0].toUpperCase(),
                    style: t.titleLarge?.copyWith(color: K.accentInk, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(me.name, style: t.titleMedium),
                      Text(me.phone ?? 'No phone', style: t.bodySmall),
                    ],
                  ),
                ),
                const Icon(Icons.edit_outlined, color: K.onSurfaceVariant, size: 20),
              ],
            ),
          ),
          if (offer != null) ...[
            const SectionTitle('My offer'),
            KCard(
              child: Row(
                children: [
                  const Icon(Icons.handshake_outlined, color: K.accent),
                  const SizedBox(width: 12),
                  Expanded(child: Text(offer.capabilities.map((c) => c.label).join(', '), style: t.bodyLarge)),
                  TextButton(onPressed: () => store.stopOffer(offer), child: const Text('Stop')),
                ],
              ),
            ),
          ],
          const SectionTitle('AI'),
          const AiCard(),
          const SectionTitle('Demo'),
          KCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('A made-up flood and fire in Melaka, with needs, volunteers and relief centres.', style: t.bodyMedium),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: store.demoLoading
                            ? null
                            : () async {
                                await store.loadDemo();
                                if (context.mounted) toast(context, 'Demo crisis loaded');
                              },
                        child: store.demoLoading
                            ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
                            : Text(store.hasDemo ? 'Reload' : 'Load demo'),
                      ),
                    ),
                    if (store.hasDemo) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            await store.removeDemo();
                            if (context.mounted) toast(context, 'Demo removed');
                          },
                          child: const Text('Remove'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FutureBuilder<int>(
            future: store.changeCount(),
            builder: (context, snap) => Text('Sanad 1.0 · works offline · ${snap.data ?? 0} changes logged', style: t.bodySmall, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final store = StoreScope.read(context);
    final name = TextEditingController(text: store.me!.name);
    final phone = TextEditingController(text: store.me!.phone ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Edit profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Name'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phone,
              decoration: const InputDecoration(labelText: 'Phone (optional)'),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) await store.saveProfile(name.text, phone.text);
  }
}
