import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../sos/sos_page.dart';
import 'ai_card.dart';
import 'welcome_page.dart';

class MePage extends StatelessWidget {
  const MePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final me = store.me!;
    final offer = store.myOffer;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        // Clear of the status bar on top and the floating nav bar below.
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 8, 16, 120),
        children: [
          Headline(t('Me')),
          KCard(
            onTap: () => _editProfile(context),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: K.accentSoft,
                  child: Text(
                    me.name.isEmpty ? '?' : me.name[0].toUpperCase(),
                    style: tt.titleLarge?.copyWith(color: K.accentInk, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(me.name, style: tt.titleMedium),
                      Text(me.phone ?? t('No phone'), style: tt.bodySmall),
                    ],
                  ),
                ),
                const Icon(Icons.edit_rounded, color: K.onSurfaceVariant, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 58)),
            onPressed: () {
              toast(context, t('Finding you...'));
              textMyPlace(store, t('I am safe.'));
            },
            child: ButtonLabel(Icons.health_and_safety_rounded, t("I'm safe")),
          ),
          if (offer != null) ...[
            SectionTitle(t('My offer')),
            KCard(
              child: Row(
                children: [
                  const Icon(Icons.handshake_rounded, color: K.accent),
                  const SizedBox(width: 12),
                  Expanded(child: Text(listText(offer.capabilities.map((c) => t(c.label))), style: tt.bodyLarge)),
                  TextButton(onPressed: () => store.stopOffer(offer), child: Text(t('Stop'))),
                ],
              ),
            ),
          ],
          SectionTitle(t('Settings')),
          KGroup(
            children: [
              _Row(icon: Icons.language_rounded, label: t('Language'), trailing: const LanguageButton(), onTap: () => showLanguageSheet(context)),
              _Row(
                icon: Icons.battery_saver_rounded,
                label: t('Low power'),
                trailing: Switch(value: lowPower.value, onChanged: store.setLowPower),
              ),
              _Row(
                icon: Icons.info_outline_rounded,
                label: t('Limits'),
                trailing: const Icon(Icons.chevron_right_rounded, color: K.outline),
                onTap: () => showInfoSheet(context, t('Limits'), limitsText()),
              ),
            ],
          ),
          const SectionTitle('AI'),
          const AiCard(),
          SectionTitle(t('Demo')),
          KCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t('A made-up flood and fire in Melaka, with needs, volunteers and relief centres.'), style: tt.bodyMedium),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: store.demoLoading
                            ? null
                            : () async {
                                await store.loadDemo();
                                if (context.mounted) toast(context, t('Demo crisis loaded'));
                              },
                        child: store.demoLoading
                            ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
                            : Text(store.hasDemo ? t('Reload') : t('Load demo')),
                      ),
                    ),
                    if (store.hasDemo) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            await store.removeDemo();
                            if (context.mounted) toast(context, t('Demo removed'));
                          },
                          child: Text(t('Remove')),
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
            builder: (context, snap) =>
                Text(t('Sanad 1.0 · works offline · {n} changes logged', {'n': snap.data ?? 0}), style: tt.bodySmall, textAlign: TextAlign.center),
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
        title: Text(t('Edit profile')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: t('Name')),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phone,
              decoration: InputDecoration(labelText: t('Phone (optional)')),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('Cancel'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(t('Save'))),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) await store.saveProfile(name.text, phone.text);
  }
}

/// What Sanad can't do, said plainly (PLAN.md section 7, cut to what is built).
String limitsText() => [
  t('Sanad does not replace 999 or Bomba.'),
  t('Updates pass by QR code, one phone at a time. There is no mesh or cloud sync yet.'),
  t("Needs and offers stay on the phone they were posted on. QR codes don't carry them yet."),
  t('"Verified" means a key the crisis admin trusts signed it. Trust depends on who holds the keys.'),
  t('GPS can be wrong. The map needs signal to load new areas.'),
  t('Gemini is optional, needs signal and can be wrong.'),
  t('The demo crisis, people and places are made up.'),
].map((l) => '•  $l').join('\n\n');

/// One settings line: icon, label, and a control on the right.
class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget trailing;
  final VoidCallback? onTap;
  const _Row({required this.icon, required this.label, required this.trailing, this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 8, 6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Icon(icon, size: 20, color: K.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge)),
            trailing,
          ],
        ),
      ),
    ),
  );
}
