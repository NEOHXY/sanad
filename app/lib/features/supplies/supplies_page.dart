import 'package:flutter/material.dart';

import '../../domain/rules.dart';
import '../../domain/supplies.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/top_bar.dart';
import '../../ui/widgets.dart';
import '../help/cards.dart' show StoreDistance;
import 'centre_page.dart';
import 'donation_page.dart';
import 'parts.dart';
import 'pledge_page.dart';

enum _View { short, centres, pledges }

/// The Supplies tab, "What's short?": shortages across every centre, spare
/// stock that could move, the centres, and pledges on their way.
class SuppliesPage extends StatefulWidget {
  const SuppliesPage({super.key});

  @override
  State<SuppliesPage> createState() => _SuppliesPageState();
}

class _SuppliesPageState extends State<SuppliesPage> {
  _View _view = _View.short;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final ledger = s.ledger;
    final shortages = ledger.shortages;
    final open = s.eventDonations.where((d) => d.status.isOpen).length;

    final body = <Widget>[];
    if (s.event == null) {
      body.add(EmptyNote(icon: Icons.inventory_2_outlined, title: t('No crisis yet'), body: t('Scan a Sanad code to get one.')));
    } else if (ledger.centres.isEmpty) {
      body.addAll([
        EmptyNote(icon: Icons.warehouse_outlined, title: t('No relief centres yet')),
        FilledButton(onPressed: () => openCentreForm(context), child: ButtonLabel(Icons.add_rounded, t('Add a centre'))),
      ]);
    } else {
      body.addAll([
        ViewSwitch<_View>(
          items: [(_View.short, t('Short'), shortages.length), (_View.centres, t('Centres'), ledger.centres.length), (_View.pledges, t('Pledges'), open)],
          value: _view,
          onChanged: (v) => setState(() => _view = v),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: FilledButton(onPressed: () => openPledge(context), child: ButtonLabel(Icons.volunteer_activism_rounded, t('Pledge'))),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: OutlinedButton.icon(onPressed: () => showReceive(context), icon: const Icon(Icons.qr_code_scanner_rounded), label: Text(t('Receive'))),
            ),
          ],
        ),
        ...switch (_view) {
          _View.short => _short(context, ledger, shortages),
          _View.centres => _centres(context, ledger),
          _View.pledges => _pledges(context),
        },
      ]);
    }

    return SafeArea(bottom: false, child: PageBody(children: [const TopBar(), Headline(t('What\'s short?')), ...body]));
  }

  List<Widget> _short(BuildContext context, Ledger ledger, List<Gap> shortages) {
    final share = ledger.coverAll();
    final summary = share == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 18),
            child: _CoverSummary(share: share, items: shortages.length, centres: ledger.centres.where((c) => ledger.shortCount(c) > 0).length),
          );
    final bars = _CentreBars.of(ledger);
    final byCentre = bars.isEmpty ? null : KSection(t('By centre'), children: [_CentreBars(rows: bars)]);
    if (shortages.isEmpty) return [?summary, ?byCentre, EmptyNote(icon: Icons.check_circle_outline_rounded, title: t('Nothing short'))];
    final moves = ledger.transfers();
    return [
      ?summary,
      ?byCentre,
      if (moves.isNotEmpty)
        KSection(
          t('Suggested moves'),
          info: t('Spare stock at one centre, sent where it is short.'),
          children: [for (final m in moves.take(3)) _TransferCard(transfer: m)],
        ),
      KSection(
        t('Short now'),
        children: [
          KGroup(
            children: [for (final g in shortages) StockRow(gap: g, showCentre: true, onTap: () => openCentre(context, g.centre.id))],
          ),
        ],
      ),
    ];
  }

  List<Widget> _centres(BuildContext context, Ledger ledger) {
    final s = StoreScope.read(context);
    final list = [...ledger.centres]..sort((a, b) => s.kmTo(a.lat, a.lng).compareTo(s.kmTo(b.lat, b.lng)));
    return [
      KSection(t('Nearest first'), children: [for (final c in list) CentreCard(centre: c)]),
      const SizedBox(height: 8),
      Center(
        child: TextButton.icon(onPressed: () => openCentreForm(context), icon: const Icon(Icons.add_rounded), label: Text(t('Add a centre'))),
      ),
    ];
  }

  List<Widget> _pledges(BuildContext context) {
    final list = StoreScope.of(context).eventDonations;
    if (list.isEmpty) return [EmptyNote(icon: Icons.volunteer_activism_outlined, title: t('No pledges yet'), body: t('Tap Pledge to offer supplies.'))];
    return [
      KSection(t('Open first'), children: [for (final d in list) DonationCard(donation: d)]),
    ];
  }
}

/// The big ring, as in the template: how much of everything needed is there
/// or on the way, with how many items and centres are still short under it.
class _CoverSummary extends StatelessWidget {
  final double share;
  final int items;
  final int centres;
  const _CoverSummary({required this.share, required this.items, required this.centres});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return KPanel(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
      child: Column(
        children: [
          CoverRing(share: share, size: 210, color: levelColor(coverLevel(share)), label: t('covered'), icon: Icons.inventory_2_outlined),
          const SizedBox(height: 18),
          if (items > 0)
            Text(
              [
                items == 1 ? t('1 item short') : t('{n} items short', {'n': items}),
                if (centres > 0) centres == 1 ? t('at 1 centre') : t('at {n} centres', {'n': centres}),
              ].join(' '),
              textAlign: TextAlign.center,
              style: tt.titleMedium,
            ),
        ],
      ),
    );
  }
}

/// One bar per centre, lowest cover first: the name, its percent, and a bar
/// in its level colour, as in the template's list under the ring.
class _CentreBars extends StatelessWidget {
  final List<(Centre, double)> rows;
  const _CentreBars({required this.rows});

  static List<(Centre, double)> of(Ledger ledger) => [
    for (final c in ledger.centres)
      if (ledger.coverOf(c) case final share?) (c, share),
  ]..sort((a, b) => a.$2.compareTo(b.$2));

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return KPanel(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (final (c, share) in rows)
            InkWell(
              onTap: () => openCentre(context, c.id),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(c.name, style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                        ),
                        const SizedBox(width: 12),
                        Text('${coverPercent(share)}%', style: tt.labelLarge?.copyWith(color: K.onSurfaceVariant)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: LinearProgressIndicator(
                        value: share.clamp(0.0, 1.0),
                        minHeight: 10,
                        color: levelColor(coverLevel(share)),
                        backgroundColor: K.surfaceMid,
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

/// "Move 140 bottles of water": from the centre with spare to the one short.
class _TransferCard extends StatelessWidget {
  final Transfer transfer;
  const _TransferCard({required this.transfer});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final m = transfer;
    return KCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TintIcon(m.item.icon, color: K.blue, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t(m.item.label), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    Text(qtyText(m.item, m.qty), style: tt.headlineSmall),
                  ],
                ),
              ),
              Pill(distanceLabel(m.km), color: K.onSurfaceVariant, icon: Icons.route_rounded),
            ],
          ),
          const SizedBox(height: 14),
          _FromTo(from: m.from.name, to: m.to.name),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => showSendSheet(context, m),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            child: ButtonLabel(Icons.local_shipping_rounded, t('Send')),
          ),
        ],
      ),
    );
  }
}

class _FromTo extends StatelessWidget {
  final String from;
  final String to;
  const _FromTo({required this.from, required this.to});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    Widget end(String label, String name, Color c) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: metaStyle(color: c)),
          Text(
            name,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(color: K.surfaceMid, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          end(t('Spare at'), from, K.blue),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.arrow_forward_rounded, color: K.outline),
          ),
          end(t('Short at'), to, K.red),
        ],
      ),
    );
  }
}
