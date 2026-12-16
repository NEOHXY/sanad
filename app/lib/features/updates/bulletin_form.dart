import 'package:flutter/material.dart';

import '../../domain/bulletins.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

Future<void> showBulletinSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (c) => Padding(
    // Keep the fields and the button above the keyboard.
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
    child: const FractionallySizedBox(heightFactor: 0.92, child: _BulletinSheet()),
  ),
);

const _lifetimes = [(Duration(hours: 3), '3 h'), (Duration(hours: 12), '12 h'), (Duration(days: 1), '1 day'), (Duration(days: 3), '3 days')];

/// A coordinator writes, signs and posts one bulletin.
class _BulletinSheet extends StatefulWidget {
  const _BulletinSheet();

  @override
  State<_BulletinSheet> createState() => _BulletinSheetState();
}

class _BulletinSheetState extends State<_BulletinSheet> {
  BulletinCategory? _category;
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _area = TextEditingController();
  Duration _life = const Duration(hours: 12);
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _area.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    setState(() => _busy = true);
    final s = StoreScope.read(context);
    await s.postBulletin(category: _category!, title: _title.text, body: _body.text, area: _area.text, expiresIn: _life);
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, t('Signed and posted. Share it by QR.'));
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final key = s.myKey;
    final ready = _category != null && _title.text.trim().isNotEmpty && !_busy;
    final signer = key == null ? '' : (key.isAdmin ? t('Event admin') : '${key.cert!.name} · ${key.cert!.org}');
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 8, 0),
          child: Row(
            children: [
              const Spacer(),
              IconButton(tooltip: t('Close'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            children: [
              Text(t('New bulletin'), style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in BulletinCategory.values)
                    ChoiceChip(
                      avatar: Icon(c.icon, size: 18, color: _category == c ? K.navy : K.onSurfaceVariant),
                      label: Text(t(c.label)),
                      selected: _category == c,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _category = c),
                    ),
                ],
              ),
              FieldLabel(t('Title')),
              TextField(
                controller: _title,
                maxLength: 60,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: t('e.g. Bridge closed')),
              ),
              FieldLabel(t('Details')),
              TextField(
                controller: _body,
                maxLength: 200,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: t('What should people do?')),
              ),
              FieldLabel(t('Where')),
              TextField(
                controller: _area,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(hintText: t('e.g. Main road')),
              ),
              FieldLabel(t('Expires in')),
              Wrap(
                spacing: 8,
                children: [
                  for (final (d, label) in _lifetimes)
                    ChoiceChip(label: Text(t(label)), selected: _life == d, showCheckmark: false, onSelected: (_) => setState(() => _life = d)),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Icon(Icons.draw_rounded, size: 16, color: K.outline),
                  const SizedBox(width: 6),
                  Expanded(child: Text('${t('Signed as')} $signer'.toUpperCase(), style: monoCaps())),
                ],
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                onPressed: ready ? _post : null,
                icon: const Icon(Icons.verified_rounded),
                label: Text(t('Sign and post')),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
