import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

void openMedical(BuildContext context) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const MedicalPage()));

/// Medical info, like a phone's medical ID: blood type, allergies,
/// conditions and medicines, and who to call. It stays on this phone and
/// shows on the SOS page.
class MedicalPage extends StatefulWidget {
  const MedicalPage({super.key});

  @override
  State<MedicalPage> createState() => _MedicalPageState();
}

class _MedicalPageState extends State<MedicalPage> {
  late final MedicalInfo _m = StoreScope.read(context).medical;
  late String? _blood = _m.bloodType;
  late final _allergies = TextEditingController(text: _m.allergies);
  late final _conditions = TextEditingController(text: _m.conditions);
  late final _name = TextEditingController(text: _m.contactName);
  late final _phone = TextEditingController(text: _m.contactPhone);

  @override
  void dispose() {
    for (final c in [_allergies, _conditions, _name, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final nav = Navigator.of(context);
    await StoreScope.read(context).saveMedical(
      MedicalInfo(
        bloodType: _blood,
        allergies: _allergies.text.trim(),
        conditions: _conditions.text.trim(),
        contactName: _name.text.trim(),
        contactPhone: _phone.text.trim(),
      ),
    );
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(t('Medical info'))),
      body: SafeArea(
        child: PageBody(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            Row(
              children: [
                const Icon(Icons.lock_outline_rounded, size: 18, color: K.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(t('Stays on this phone. Shown on the SOS page.'), style: tt.bodyMedium?.copyWith(color: K.onSurfaceVariant)),
                ),
              ],
            ),
            FieldLabel(t('Blood type')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final b in MedicalInfo.bloodTypes)
                  ChoiceChip(
                    label: Text(b, textDirection: TextDirection.ltr),
                    selected: _blood == b,
                    onSelected: (on) => setState(() => _blood = on ? b : null),
                  ),
                ChoiceChip(label: Text(t("Don't know")), selected: _blood == null, onSelected: (_) => setState(() => _blood = null)),
              ],
            ),
            FieldLabel(t('Allergies')),
            TextField(controller: _allergies, textCapitalization: TextCapitalization.sentences, maxLines: null),
            FieldLabel(t('Conditions and medicines')),
            TextField(controller: _conditions, textCapitalization: TextCapitalization.sentences, maxLines: null),
            FieldLabel(t('Emergency contact')),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: t('Name')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: t('Phone')),
            ),
            const SizedBox(height: 28),
            FilledButton(onPressed: _save, child: Text(t('Save'))),
          ],
        ),
      ),
    );
  }
}

/// The SOS page's medical card: what a helper needs to know, and a button
/// to call the emergency contact. With nothing filled in, a link to add it.
class MedicalCard extends StatelessWidget {
  const MedicalCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final m = s.medical;
    final tt = Theme.of(context).textTheme;
    const pink = Color(0xFFFF8A80);
    if (m.isEmpty) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: pink),
          onPressed: () => openMedical(context),
          icon: const Icon(Icons.medical_information_rounded),
          label: Text(t('Add medical info')),
        ),
      );
    }
    // A blood type such as "O+" keeps its order inside Arabic.
    Widget line(String label, String value, {bool ltr = false}) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: tt.bodySmall?.copyWith(color: Colors.white70)),
          Text(
            value,
            textDirection: ltr ? TextDirection.ltr : null,
            style: tt.bodyLarge?.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: K.nightCard,
        borderRadius: K.rCard,
        border: Border.all(color: K.nightLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.medical_information_rounded, color: pink, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(t('Medical info'), style: tt.titleSmall?.copyWith(color: Colors.white70)),
              ),
              IconButton(
                tooltip: t('Edit'),
                onPressed: () => openMedical(context),
                icon: const Icon(Icons.edit_rounded, color: Colors.white70, size: 20),
              ),
            ],
          ),
          if (s.me != null && s.me!.name.isNotEmpty) Text(s.me!.name, style: tt.titleLarge?.copyWith(color: Colors.white)),
          if (m.bloodType != null) line(t('Blood type'), m.bloodType!, ltr: true),
          if (m.allergies.isNotEmpty) line(t('Allergies'), m.allergies),
          if (m.conditions.isNotEmpty) line(t('Conditions and medicines'), m.conditions),
          if (m.contactPhone.isNotEmpty) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                side: const BorderSide(color: K.nightLine, width: 1.5),
              ),
              onPressed: () => launchUrl(Uri(scheme: 'tel', path: m.contactPhone)),
              icon: const Icon(Icons.call_rounded),
              label: Text(t('Call {name}', {'name': m.contactName.isEmpty ? m.contactPhone : m.contactName})),
            ),
          ],
        ],
      ),
    );
  }
}
