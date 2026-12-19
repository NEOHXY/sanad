import 'package:flutter/material.dart';

import '../../domain/rules.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../sos/sos_page.dart';
import 'ai_card.dart';
import 'history_page.dart';
import 'medical_page.dart';
import 'welcome_page.dart';

class MePage extends StatelessWidget {
  const MePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final me = store.me!;
    final offer = store.myOffer;
    final tt = Theme.of(context).textTheme;
    final counts = myCounts(store.needs.values, me.id);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        // Clear of the status bar on top and the nav bar below.
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 8, 16, 40),
        children: [
          Text(
            t('Profile'),
            textAlign: TextAlign.center,
            style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: 12),
          // The profile, as in the template: a big initial, the name and phone
          // (tap to edit), then the three counts, straight on the white page.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              children: [
                Semantics(
                  button: true,
                  label: t('Edit profile'),
                  child: InkWell(
                    borderRadius: K.rCard,
                    onTap: () => _editProfile(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 52,
                            backgroundColor: K.tintRose,
                            child: Text(
                              me.name.isEmpty ? '?' : me.name[0].toUpperCase(),
                              style: tt.displaySmall?.copyWith(fontWeight: FontWeight.w400, color: K.accentInk),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  me.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w500),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.edit_outlined, size: 18, color: K.outline),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(me.phone ?? t('No phone'), style: tt.bodyMedium?.copyWith(color: K.outline)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: StatChip(icon: Icons.campaign_outlined, value: '${counts.posted}', label: t('Posted'), color: K.amber),
                    ),
                    Expanded(
                      child: StatChip(icon: Icons.volunteer_activism_outlined, value: '${counts.helped}', label: t('Helped'), color: K.green),
                    ),
                    Expanded(
                      child: FutureBuilder<int>(
                        future: store.changeCount(),
                        builder: (context, snap) => StatChip(icon: Icons.history_rounded, value: '${snap.data ?? 0}', label: t('Changes'), color: K.blue),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: () {
              toast(context, t('Finding you...'));
              textMyPlace(store, t('I am safe.'));
            },
            child: ButtonLabel(Icons.health_and_safety_outlined, t("I'm safe")),
          ),
          const SizedBox(height: 12),
          OutlineRow(
            icon: Icons.medical_information_outlined,
            label: t('Medical info'),
            trailing: store.medical.bloodType == null ? null : Text(store.medical.bloodType!, textDirection: TextDirection.ltr, style: tt.titleMedium),
            onTap: () => openMedical(context),
          ),
          const SizedBox(height: 8),
          OutlineRow(icon: Icons.receipt_long_outlined, label: t('History'), onTap: () => openHistory(context)),
          if (offer != null) ...[
            SectionTitle(t('My offer')),
            KCard(
              child: Row(
                children: [
                  const Icon(Icons.handshake_outlined, color: K.accent),
                  const SizedBox(width: 12),
                  Expanded(child: Text(listText(offer.capabilities.map((c) => t(c.label))), style: tt.bodyLarge)),
                  TextButton(onPressed: () => store.stopOffer(offer), child: Text(t('Stop'))),
                ],
              ),
            ),
          ],
          SectionTitle(t('Settings')),
          OutlineRow(icon: Icons.language_outlined, label: t('Language'), trailing: const LanguageButton(), onTap: () => showLanguageSheet(context)),
          const SizedBox(height: 8),
          OutlineRow(
            icon: Icons.battery_saver_outlined,
            label: t('Low power'),
            trailing: Switch(value: lowPower.value, onChanged: store.setLowPower),
            onTap: () => store.setLowPower(!lowPower.value),
          ),
          const SizedBox(height: 8),
          OutlineRow(icon: Icons.info_outline_rounded, label: t('Limits'), onTap: () => showInfoSheet(context, t('Limits'), limitsText())),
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
          Text(
            t('Sanad 1.0 · works offline'),
            style: tt.bodySmall?.copyWith(color: K.outline),
            textAlign: TextAlign.center,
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
  t('Updates, requests and helpers pass by QR code, one phone at a time. There is no mesh or cloud sync yet.'),
  t('Two helpers on different phones can take the same request before their phones swap codes. Check the request before you go.'),
  t('"Verified" means a key the crisis admin trusts signed it. Trust depends on who holds the keys.'),
  t('GPS can be wrong. The map needs signal to load new areas.'),
  t('Gemini is optional, needs signal and can be wrong.'),
  t('The demo crisis, people and places are made up.'),
].map((l) => '•  $l').join('\n\n');
