import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/rules.dart';
import '../../domain/supplies.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../help/cards.dart' show StoreDistance, agoText;
import 'centre_page.dart';
import 'donation_page.dart';

Color levelColor(Level l) => switch (l) {
  Level.short => K.red,
  Level.low => K.orange,
  Level.ok => K.green,
  Level.spare => K.blue,
};

/// The soft colour of a level, for the ring's arcs and the bars.
Color levelPastel(Level l) => switch (l) {
  Level.short => K.barRed,
  Level.low => K.barYellow,
  Level.ok => K.barGreen,
  Level.spare => K.barBlue,
};

Color donationColor(DonationStatus s) => switch (s) {
  DonationStatus.pledged => K.amber,
  DonationStatus.inTransit => K.blue,
  DonationStatus.received => K.green,
  DonationStatus.cancelled => K.outline,
};

/// "140 bottles".
String qtyText(SupplyItem item, int n) => '$n ${t(item.unit)}';

/// "Water 40 bottles · Diapers 6 packs".
String itemsText(Map<SupplyItem, int> items) => [for (final e in items.entries) '${t(e.key.label)} ${qtyText(e.key, e.value)}'].join(' · ');

void openCentre(BuildContext context, String id) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CentrePage(centreId: id)));

void openDonation(BuildContext context, String id) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DonationPage(donationId: id)));

/// A number with − and + on each side; the number can be typed too.
class QtyField extends StatefulWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final int step;
  final int? max;
  const QtyField({super.key, required this.value, required this.onChanged, this.step = 1, this.max});

  @override
  State<QtyField> createState() => _QtyFieldState();
}

class _QtyFieldState extends State<QtyField> {
  late final _c = TextEditingController(text: '${widget.value}');

  @override
  void didUpdateWidget(QtyField old) {
    super.didUpdateWidget(old);
    if (int.tryParse(_c.text) != widget.value) _c.text = '${widget.value}';
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _set(int v) {
    var n = v < 0 ? 0 : v;
    if (widget.max != null && n > widget.max!) n = widget.max!;
    _c.text = '$n';
    widget.onChanged(n);
  }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Step(icon: Icons.remove_rounded, label: t('Less'), onTap: widget.value <= 0 ? null : () => _set(widget.value - widget.step)),
      SizedBox(
        width: 64,
        child: TextField(
          controller: _c,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
          style: const TextStyle(fontFamily: K.font, fontSize: 18, fontWeight: FontWeight.w500, color: K.onSurface),
          decoration: const InputDecoration(
            isDense: true,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 8),
          ),
          // Select the number on tap so typing replaces it.
          onTap: () => _c.selection = TextSelection(baseOffset: 0, extentOffset: _c.text.length),
          onChanged: (s) {
            final n = int.tryParse(s) ?? 0;
            if (widget.max != null && n > widget.max!) {
              _set(widget.max!);
              return;
            }
            if (s.length > 1 && s.startsWith('0')) {
              _c.value = TextEditingValue(
                text: '$n',
                selection: TextSelection.collapsed(offset: '$n'.length),
              );
            }
            widget.onChanged(n);
          },
        ),
      ),
      _Step(
        icon: Icons.add_rounded,
        label: t('More'),
        onTap: widget.max != null && widget.value >= widget.max! ? null : () => _set(widget.value + widget.step),
      ),
    ],
  );
}

class _Step extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _Step({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: label,
    child: Material(
      color: onTap == null ? K.surfaceMid : K.accentSoft,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox.square(dimension: 48, child: Icon(icon, size: 22, color: onTap == null ? K.outline : K.accentInk)),
      ),
    ),
  );
}

/// How much of the need is covered: a thin bar, the part on the way paler.
class CoverBar extends StatelessWidget {
  final Gap gap;
  const CoverBar(this.gap, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = levelColor(gap.level);
    final need = gap.needed == 0 ? 1 : gap.needed;
    final have = (gap.onHand / need).clamp(0.0, 1.0);
    final coming = ((gap.onHand + gap.incoming) / need).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        height: 8,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: K.surfaceMid),
            FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: coming,
              child: ColoredBox(color: color.withValues(alpha: 0.3)),
            ),
            FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: have,
              child: ColoredBox(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// One item at a centre: icon, how much is there of how much needed, a bar,
/// and its level.
class StockRow extends StatelessWidget {
  final Gap gap;
  final bool showCentre;
  final VoidCallback? onTap;
  const StockRow({super.key, required this.gap, this.showCentre = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final g = gap;
    final color = levelColor(g.level);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            TintIcon(g.item.icon, color: color, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t(g.item.label),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusChip(label: t(g.level.label), icon: g.level.icon, color: color),
                    ],
                  ),
                  const SizedBox(height: 4),
                  MetaLine([
                    if (showCentre) g.centre.name,
                    g.needed > 0 ? t('{have} of {need}', {'have': g.onHand, 'need': qtyText(g.item, g.needed)}) : qtyText(g.item, g.onHand),
                    if (g.short > 0) t('{n} short', {'n': g.short}),
                    if (g.incoming > 0) t('{n} on the way', {'n': g.incoming}),
                  ], color: K.onSurfaceVariant),
                  if (g.needed > 0) ...[const SizedBox(height: 8), CoverBar(g)],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A centre: who runs it, how far, and what it is short of.
class CentreCard extends StatelessWidget {
  final Centre centre;
  const CentreCard({super.key, required this.centre});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final gaps = s.ledger.gapsOf(centre);
    final short = gaps.where((g) => g.short > 0).toList();
    final spare = gaps.where((g) => g.spare > 0).toList();
    final share = s.ledger.coverOf(centre);
    return KCard(
      onTap: () => openCentre(context, centre.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (share == null) TintIcon(centre.kind.icon, size: 56) else CoverRing(share: share, size: 56, color: levelColor(coverLevel(share))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      centre.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w500),
                    ),
                    MetaLine([t(centre.kind.label), distanceLabel(s.kmTo(centre.lat, centre.lng))]),
                  ],
                ),
              ),
              if (short.isEmpty)
                StatusChip(label: t('All good'), icon: Icons.check_rounded, color: K.green)
              else
                StatusChip(label: t('{n} short', {'n': short.length}), icon: Icons.priority_high_rounded, color: K.red),
            ],
          ),
          if (short.isNotEmpty || spare.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final g in short.take(4)) Pill(t(g.item.label), color: levelColor(g.level), icon: g.item.icon),
                for (final g in spare.take(2)) Pill(t('Spare {item}', {'item': t(g.item.label).toLowerCase()}), color: K.blue, icon: g.item.icon),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A pledge or a transfer: what, where to, from whom, and its status.
class DonationCard extends StatelessWidget {
  final Donation donation;
  const DonationCard({super.key, required this.donation});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final d = donation;
    final color = donationColor(d.status);
    final to = s.centres[d.centreId]?.name ?? t('Unknown centre');
    return KCard(
      onTap: () => openDonation(context, d.id),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TintIcon(d.isTransfer ? Icons.swap_horiz_rounded : Icons.volunteer_activism_rounded, color: color, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  itemsText(d.items),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                MetaLine([
                  t('to {place}', {'place': to}),
                  d.donorName,
                  agoText(d.createdAt, s.now()),
                ], color: K.onSurfaceVariant),
                const SizedBox(height: 10),
                StatusChip(label: t(d.status.label), icon: d.status.icon, color: color),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
