import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// The AI switch on the Me tab, and where the Gemini key is set.
class AiCard extends StatelessWidget {
  const AiCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final keyText = s.hasMyKey
        ? t('Your key')
        : s.hasBuildKey
        ? t('Built-in key')
        : t('No key yet');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KGroup(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
              child: Row(
                children: [
                  const TintIcon(Icons.auto_awesome_rounded, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t('Gemini AI'), style: tt.titleMedium),
                        Text(t('Reads typed requests and call notes. Sums up updates.'), style: tt.bodySmall),
                      ],
                    ),
                  ),
                  Switch(
                    value: s.aiOn,
                    onChanged: (on) async {
                      await s.setAiOn(on);
                      if (on && !s.hasMyKey && !s.hasBuildKey && context.mounted) await showAiKeySheet(context);
                    },
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: () => showAiKeySheet(context),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 14),
                child: Row(
                  children: [
                    const Icon(Icons.key_rounded, size: 20, color: K.onSurfaceVariant),
                    const SizedBox(width: 12),
                    Expanded(child: Text(t('Key'), style: tt.bodyLarge)),
                    Text(keyText, style: metaStyle(color: s.hasMyKey || s.hasBuildKey ? ink(K.green) : ink(K.amber), size: 13.5)),
                    const Icon(Icons.chevron_right_rounded, color: K.outline),
                  ],
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 4, 0),
          child: Text(t('When on, only typed requests, call notes and verified updates go to Google.'), style: tt.bodySmall),
        ),
      ],
    );
  }
}

/// Paste or remove a Gemini key. It is kept on this phone only.
Future<void> showAiKeySheet(BuildContext context) =>
    showModalBottomSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const _KeySheet());

class _KeySheet extends StatefulWidget {
  const _KeySheet();

  @override
  State<_KeySheet> createState() => _KeySheetState();
}

class _KeySheetState extends State<_KeySheet> {
  final _key = TextEditingController();
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _key.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final nav = Navigator.of(context);
    final m = ScaffoldMessenger.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t('Gemini key'), style: tt.headlineSmall),
              const SizedBox(height: 4),
              Text(t('Make one in Google AI Studio. It stays on this phone.'), style: tt.bodyMedium?.copyWith(color: K.onSurfaceVariant)),
              const SizedBox(height: 16),
              TextField(
                controller: _key,
                obscureText: !_show,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.visiblePassword,
                decoration: InputDecoration(
                  hintText: s.hasMyKey ? t('Paste a new key') : t('Paste your key'),
                  suffixIcon: IconButton(
                    tooltip: _show ? t('Hide') : t('Show'),
                    onPressed: () => setState(() => _show = !_show),
                    icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 58)),
                onPressed: _key.text.trim().length < 20
                    ? null
                    : () async {
                        await s.setAiKey(_key.text);
                        if (!s.aiOn) await s.setAiOn(true);
                        nav.pop();
                        toastOn(m, t('Key saved. Gemini is on.'));
                      },
                child: Text(t('Save')),
              ),
              if (s.hasMyKey) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    await s.setAiKey('');
                    nav.pop();
                    toastOn(m, t('Key removed'));
                  },
                  child: Text(t('Remove my key')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
