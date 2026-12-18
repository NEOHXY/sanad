import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../../domain/rules.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'cards.dart';
import 'need_detail.dart';

/// Opens the card for one need over the map, as in the reference: a white
/// card with the category, a big title, key facts, one green action, and a
/// grey footer with who posted it.
Future<void> showNeedCard(BuildContext context, String needId) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  barrierColor: const Color(0x33000000),
  builder: (_) => _NeedCard(needId: needId),
);

class _NeedCard extends StatelessWidget {
  final String needId;
  const _NeedCard({required this.needId});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final n = store.needs[needId];
    if (n == null) return const SizedBox.shrink();
    final now = store.now();
    final tt = Theme.of(context).textTheme;
    final color = needColor(n, now);
    final mine = n.createdById == store.me?.id;
    final canGo = n.status == NeedStatus.open && !mine;
    final helpers = n.status == NeedStatus.open ? store.matchesFor(n).map((m) => m.offer.name).toList() : const <String>[];
    void details() {
      final nav = Navigator.of(context)..pop();
      nav.push(MaterialPageRoute<void>(builder: (_) => NeedDetail(needId: n.id)));
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: Container(
          decoration: BoxDecoration(color: K.surfaceMid, borderRadius: BorderRadius.circular(40)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(40), boxShadow: K.shadow),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TintIcon(n.category.icon, color: color, size: 34),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            t(n.category.label),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(label: t(needStatusLabel(n, now)), icon: needStatusIcon(n, now), color: color),
                        const Spacer(),
                        if (helpers.isNotEmpty) _Faces(names: helpers),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(n.note.isNotEmpty ? n.note : needTitle(n), maxLines: 3, overflow: TextOverflow.ellipsis, style: tt.headlineMedium),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 16,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _Fact(Icons.group_rounded, peopleText(n.people)),
                        _Fact(Icons.near_me_rounded, distanceLabel(store.kmTo(n.lat, n.lng))),
                        _Fact(Icons.schedule_rounded, agoText(n.createdAt, now)),
                      ],
                    ),
                    if (n.signs.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(n.signs.map((s) => t(s.label)).join(' · '), style: tt.bodyLarge?.copyWith(color: K.red)),
                    ],
                    if (n.flags.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(listText(n.flags.map((f) => t(f.label))), style: tt.bodyLarge?.copyWith(color: K.onSurfaceVariant)),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: canGo
                          ? FilledButton(
                              onPressed: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                final nav = Navigator.of(context);
                                final store = StoreScope.read(context);
                                final ok = await store.moveNeed(n, NeedStatus.claimed);
                                nav.pop();
                                ok
                                    ? toastUndo(messenger, t('You took this. Go safely.'), () => store.giveBack(n))
                                    : toastOn(messenger, t('Someone already took this.'));
                              },
                              child: ButtonLabel(Icons.directions_run_rounded, t('I\'ll go')),
                            )
                          : FilledButton(onPressed: details, child: ButtonLabel(Icons.arrow_forward_rounded, t('See details'))),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(22, 14, 16, 14),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.white,
                      child: Text(
                        n.createdByName.isEmpty ? '?' : n.createdByName[0].toUpperCase(),
                        style: tt.titleMedium?.copyWith(color: K.accentInk, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t('Posted by'), style: metaStyle(color: K.accentInk)),
                          Text(
                            mine ? '${n.createdByName} (${t('you')})' : n.createdByName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    RoundIconButton(icon: Icons.open_in_full_rounded, label: t('See details'), size: 48, onTap: details),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A fact with its icon in a small green circle ("2.4 km").
class _Fact extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Fact(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(color: K.accent, shape: BoxShape.circle),
        child: Icon(icon, size: 14, color: Colors.white),
      ),
      const SizedBox(width: 6),
      Text(
        text,
        style: const TextStyle(fontFamily: K.font, fontSize: 15, fontWeight: FontWeight.w700, color: K.onSurface),
      ),
    ],
  );
}

/// Up to three helpers who fit, as overlapping initials, and a green "+n"
/// for the rest.
class _Faces extends StatelessWidget {
  final List<String> names;
  const _Faces({required this.names});

  @override
  Widget build(BuildContext context) {
    final shown = names.take(3).toList();
    final rest = names.length - shown.length;
    const d = 34.0;
    return Semantics(
      label: t('{n} helpers fit', {'n': names.length}),
      child: ExcludeSemantics(
        child: SizedBox(
          height: d,
          width: d + (shown.length - 1) * 22 + (rest > 0 ? 50 : 0),
          child: Stack(
            children: [
              for (final (i, name) in shown.indexed)
                PositionedDirectional(
                  start: i * 22.0,
                  child: Container(
                    width: d,
                    height: d,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: K.accentSoft,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Text(
                      name.isEmpty ? '?' : name[0].toUpperCase(),
                      style: TextStyle(fontFamily: K.font, fontSize: 14, fontWeight: FontWeight.w700, color: K.accentInk),
                    ),
                  ),
                ),
              if (rest > 0)
                PositionedDirectional(
                  start: (shown.length - 1) * 22.0 + d - 6,
                  child: Container(
                    height: d,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: K.accent,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Text(
                      '+$rest',
                      style: const TextStyle(fontFamily: K.font, fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
