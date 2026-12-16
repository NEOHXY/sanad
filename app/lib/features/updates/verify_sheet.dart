import 'package:flutter/material.dart';

import '../../domain/bulletins.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../help/cards.dart' show agoText;

enum _State { ok, fail, unknown }

/// The chain behind a bulletin, drawn like a sanad: the update, who signed
/// it, and the crisis key that vouches for them.
Future<void> showVerifySheet(BuildContext context, Bulletin b) =>
    showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => _VerifySheet(b));

class _VerifySheet extends StatelessWidget {
  final Bulletin b;
  const _VerifySheet(this.b);

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final trust = s.trustOf(b);
    final rootKey = s.events[b.eventId]?.rootKey;
    final check = trust?.check;
    final now = s.now();
    final c = b.cert;

    // Which link in the chain broke.
    final updateState = switch (check) {
      Check.verified => _State.ok,
      Check.badSignature => _State.fail,
      _ => _State.unknown,
    };
    final certState = switch (check) {
      Check.verified || Check.badSignature => _State.ok,
      Check.badCert || Check.certExpired => _State.fail,
      _ => _State.unknown,
    };
    final rootState = check == Check.noKey ? _State.fail : (check == null ? _State.unknown : _State.ok);

    final nodes = <Widget>[
      _Node(
        icon: b.category.icon,
        title: b.title,
        sub: '${t(b.category.label)} · ${agoText(b.createdAt, now)}',
        state: updateState,
        note: check == Check.badSignature ? t(Check.badSignature.reason) : null,
      ),
      if (c != null)
        _Node(
          icon: Icons.badge_rounded,
          title: t('Signed by {name}', {'name': c.name}),
          sub: c.org,
          state: certState,
          note: certState == _State.fail ? t(check!.reason) : null,
        ),
      _Node(
        icon: Icons.key_rounded,
        title: c == null ? t('Signed by the event admin') : t('Certified by the event admin'),
        sub: s.events[b.eventId]?.name ?? '',
        state: c == null && check == Check.badCert ? _State.fail : rootState,
        note: c == null && check == Check.badCert ? t('Not the crisis key') : (check == Check.noKey ? t(Check.noKey.reason) : null),
        fingerprintOf: rootKey,
        last: true,
      ),
    ];

    final ok = trust?.ok ?? false;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t('Who signed this?'), style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            ...nodes,
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: (ok ? K.green : K.red).withValues(alpha: 0.08), borderRadius: K.r16),
              child: Row(
                children: [
                  Icon(ok ? Icons.verified_rounded : Icons.gpp_maybe_rounded, color: ok ? K.green : K.red),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      ok ? t('Checked on this phone. No internet needed.') : t('Unverified — do not forward'),
                      style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, color: ok ? K.green : K.red),
                    ),
                  ),
                ],
              ),
            ),
            if (rootKey != null) ...[
              const SizedBox(height: 8),
              Text(t('Compare the crisis key with the one your organiser posted.'), style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

/// One link in the chain: a round icon with a tick or a cross, joined to the
/// next by a line.
class _Node extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  final _State state;
  final String? note;
  final String? fingerprintOf;
  final bool last;
  const _Node({required this.icon, required this.title, required this.sub, required this.state, this.note, this.fingerprintOf, this.last = false});

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _State.ok => K.green,
      _State.fail => K.red,
      _State.unknown => K.outline,
    };
    final text = Theme.of(context).textTheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: color.withValues(alpha: 0.10), shape: BoxShape.circle),
                      child: Icon(icon, color: color, size: 22),
                    ),
                    PositionedDirectional(
                      end: -2,
                      bottom: -2,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Icon(
                          switch (state) {
                            _State.ok => Icons.check_circle_rounded,
                            _State.fail => Icons.cancel_rounded,
                            _State.unknown => Icons.help_rounded,
                          },
                          size: 18,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                if (!last)
                  Expanded(
                    child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 4), color: K.outlineVariant),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 2, bottom: last ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleSmall),
                  if (sub.isNotEmpty) Text(sub, style: text.bodySmall),
                  if (note != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        note!,
                        style: text.bodySmall?.copyWith(color: K.red, fontWeight: FontWeight.w600),
                      ),
                    ),
                  if (fingerprintOf != null)
                    FutureBuilder<String>(
                      future: fingerprint(fingerprintOf!),
                      builder: (_, snap) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('${t('Crisis key')} ${snap.data ?? '…'}'.toUpperCase(), style: monoCaps(color: K.onSurfaceVariant)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
