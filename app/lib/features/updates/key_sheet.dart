import 'package:flutter/material.dart';

import '../../data/seed.dart' show demoEventId;
import '../../domain/bulletins.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'qr_share.dart';
import 'updates_page.dart' show openScan;

/// Who can sign in this crisis. A coordinator scans the key code from the
/// event admin; the event admin hands out those codes.
Future<void> showKeySheet(BuildContext context) =>
    showModalBottomSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const _KeySheet());

class _KeySheet extends StatelessWidget {
  const _KeySheet();

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final key = s.myKey;
    final event = s.event;
    final text = Theme.of(context).textTheme;
    final root = event?.rootKey;

    final fp = root == null
        ? const SizedBox.shrink()
        : FutureBuilder<String>(
            future: fingerprint(root),
            builder: (_, snap) => Text('${t('Crisis key')} ${snap.data ?? '…'}'.toUpperCase(), style: monoCaps(color: K.onSurfaceVariant)),
          );

    final List<Widget> body;
    if (key == null) {
      body = [
        Text(t('Coordinator?'), style: text.headlineSmall),
        const SizedBox(height: 8),
        Text(t('Scan the key code from your event admin.'), style: text.bodyLarge?.copyWith(color: K.onSurfaceVariant)),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () {
            final nav = Navigator.of(context)..pop();
            openScan(nav.context);
          },
          icon: const Icon(Icons.qr_code_scanner_rounded),
          label: Text(t('Scan key')),
        ),
        if (event?.id == demoEventId) ...[
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () async {
              await s.useDemoKey();
              if (!context.mounted) return;
              Navigator.pop(context);
              toast(context, t('Signing as the demo village head.'));
            },
            child: Text(t('Use demo key')),
          ),
        ],
        const SizedBox(height: 16),
        fp,
      ];
    } else if (key.isAdmin) {
      body = [
        Text(t('Event admin'), style: text.headlineSmall),
        const SizedBox(height: 8),
        Text(t('You hold the crisis key. Post it where people can check it.'), style: text.bodyLarge?.copyWith(color: K.onSurfaceVariant)),
        const SizedBox(height: 12),
        fp,
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () {
            final nav = Navigator.of(context)..pop();
            _showAddCoordinator(nav.context);
          },
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: Text(t('Add coordinator')),
        ),
      ];
    } else {
      final c = key.cert!;
      body = [
        Text(t('Your coordinator key'), style: text.headlineSmall),
        const SizedBox(height: 12),
        Text(c.name, style: text.titleMedium),
        Text(c.org, style: text.bodyMedium?.copyWith(color: K.onSurfaceVariant)),
        const SizedBox(height: 8),
        Text(
          t('Valid until {date}', {'date': MaterialLocalizations.of(context).formatMediumDate(c.expiresAt)}).toUpperCase(),
          style: monoCaps(color: K.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        fp,
        const SizedBox(height: 20),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: K.red),
          onPressed: () async {
            await s.removeKey(key.eventId);
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(t('Stop signing on this phone')),
        ),
      ];
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: body),
      ),
    );
  }
}

Future<void> _showAddCoordinator(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (c) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
    child: const _AddCoordinator(),
  ),
);

class _AddCoordinator extends StatefulWidget {
  const _AddCoordinator();

  @override
  State<_AddCoordinator> createState() => _AddCoordinatorState();
}

class _AddCoordinatorState extends State<_AddCoordinator> {
  final _name = TextEditingController();
  final _org = TextEditingController();
  Duration _valid = const Duration(days: 7);
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
    _org.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _org.dispose();
    super.dispose();
  }

  Future<void> _make() async {
    setState(() => _busy = true);
    final s = StoreScope.read(context);
    final code = await s.issueCoordinatorKey(name: _name.text, org: _org.text, validFor: _valid);
    if (!mounted) return;
    final nav = Navigator.of(context);
    final name = _name.text.trim();
    nav.pop();
    showQr(
      nav.context,
      frames: [code],
      title: '${t('Coordinator key')} · $name',
      warning: t('Only show this to {name}. Anyone who scans it can sign for this crisis.', {'name': name}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = _name.text.trim().isNotEmpty && _org.text.trim().isNotEmpty && !_busy;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t('Add coordinator'), style: Theme.of(context).textTheme.headlineSmall),
            FieldLabel(t('Name')),
            TextField(controller: _name, textCapitalization: TextCapitalization.words, maxLength: 40),
            FieldLabel(t('Role or group')),
            TextField(
              controller: _org,
              textCapitalization: TextCapitalization.words,
              maxLength: 50,
              decoration: InputDecoration(hintText: t('e.g. Village head')),
            ),
            FieldLabel(t('Valid for')),
            Wrap(
              spacing: 8,
              children: [
                for (final (d, label) in const [(Duration(days: 1), '1 day'), (Duration(days: 7), '7 days'), (Duration(days: 30), '30 days')])
                  ChoiceChip(label: Text(t(label)), selected: _valid == d, showCheckmark: false, onSelected: (_) => setState(() => _valid = d)),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(onPressed: ready ? _make : null, icon: const Icon(Icons.qr_code_2_rounded), label: Text(t('Make key code'))),
          ],
        ),
      ),
    );
  }
}
