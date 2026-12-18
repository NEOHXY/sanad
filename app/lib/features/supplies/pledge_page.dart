import 'package:flutter/material.dart';

import '../../domain/supplies.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'donation_page.dart';
import 'parts.dart';

void openPledge(BuildContext context, {String? centreId}) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PledgePage(centreId: centreId)));

/// Pledge goods to a centre. The items it is short of come first. Before
/// saving, Sanad warns if the pledge would give the centre more than it
/// needs, and names a centre that is short instead.
class PledgePage extends StatefulWidget {
  final String? centreId;
  const PledgePage({super.key, this.centreId});

  @override
  State<PledgePage> createState() => _PledgePageState();
}

class _PledgePageState extends State<PledgePage> {
  String? _centreId;

  /// Centre chips, the starting one first so it is in view.
  List<String> _order = const [];
  final _items = <SupplyItem, int>{};
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_centreId != null) return;
    final ledger = StoreScope.read(context).ledger;
    // Start with the given centre, or the one short of the most.
    _centreId =
        widget.centreId ??
        (ledger.centres.isEmpty ? null : ([...ledger.centres]..sort((a, b) => ledger.shortCount(b).compareTo(ledger.shortCount(a)))).first.id);
    _order = [
      ?_centreId,
      for (final c in ledger.centres)
        if (c.id != _centreId) c.id,
    ];
  }

  Future<void> _submit() async {
    final s = StoreScope.read(context);
    final items = {
      for (final e in _items.entries)
        if (e.value > 0) e.key: e.value,
    };
    final over = s.ledger.check(_centreId!, items);
    if (over.isNotEmpty) {
      final choice = await _warn(over);
      if (!mounted || choice == null) return;
      if (choice != _centreId) {
        // Switch to the centre that is short and let the person check again.
        setState(() => _centreId = choice);
        toast(context, t('Changed to {place}', {'place': s.centres[choice]?.name ?? ''}));
        return;
      }
    }
    setState(() => _saving = true);
    final d = await s.pledge(centreId: _centreId!, items: items);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => DonationPage(donationId: d.id)));
  }

  /// Returns the centre to pledge to: the same one ("Pledge anyway"), a
  /// better one, or null to go back and change the amounts.
  Future<String?> _warn(List<Oversupply> over) {
    final s = StoreScope.read(context);
    final here = s.centres[_centreId]!.name;
    final betters = {
      for (final o in over)
        if (o.better != null) o.better!.id,
    };
    final better = betters.length == 1 ? s.centres[betters.first] : null;
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) {
        final tt = Theme.of(sheet).textTheme;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: TintIcon(Icons.inventory_rounded, color: K.amber, size: 48)),
                const SizedBox(height: 12),
                Text(t('{place} may have enough', {'place': here}), textAlign: TextAlign.center, style: tt.headlineSmall),
                const SizedBox(height: 14),
                for (final o in over)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: KCard(
                      color: K.surfaceMid,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          TintIcon(o.item.icon, color: K.amber, size: 40),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t(o.item.label), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                                Text(
                                  o.stillNeeded == 0 ? t('Not needed here now') : t('Only {n} more needed here', {'n': qtyText(o.item, o.stillNeeded)}),
                                  style: tt.bodyMedium,
                                ),
                                if (o.better != null)
                                  Text(
                                    t('{place} is short of {n}', {'place': o.better!.name, 'n': qtyText(o.item, o.betterShort)}),
                                    style: tt.bodyMedium?.copyWith(color: K.red, fontWeight: FontWeight.w700),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                if (better != null) ...[
                  FilledButton(
                    onPressed: () => Navigator.pop(sheet, better.id),
                    child: ButtonLabel(Icons.alt_route_rounded, t('Send to {place}', {'place': better.name})),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton(onPressed: () => Navigator.pop(sheet, _centreId), child: Text(t('Pledge anyway'))),
                TextButton(onPressed: () => Navigator.pop(sheet), child: Text(t('Change amounts'))),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final ledger = s.ledger;
    final centre = _centreId == null ? null : ledger.centre(_centreId!);
    final any = _items.values.any((n) => n > 0);

    // Items this centre is short of first, then the rest.
    final gaps = centre == null ? const <Gap>[] : ledger.gapsOf(centre).where((g) => g.short > 0).toList();
    final shortItems = [for (final g in gaps) g.item];
    final order = [
      ...shortItems,
      for (final i in SupplyItem.values)
        if (!shortItems.contains(i)) i,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(t('Pledge supplies'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          FieldLabel(t('To')),
          SizedBox(
            height: 64,
            child: ListView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              children: [
                for (final c in [for (final id in _order) ?ledger.centre(id)]) ...[
                  _CentreChoice(centre: c, short: ledger.shortCount(c), selected: c.id == _centreId, onTap: () => setState(() => _centreId = c.id)),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          FieldLabel(t('What')),
          KGroup(
            children: [
              for (final item in order)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 10, 10),
                  child: Row(
                    children: [
                      TintIcon(item.icon, color: shortItems.contains(item) ? K.red : K.accent, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t(item.label), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                            if (shortItems.contains(item))
                              Text(t('{n} short', {'n': qtyText(item, gaps.firstWhere((g) => g.item == item).short)}), style: metaStyle(color: K.red))
                            else
                              Text(t(item.unit), style: metaStyle()),
                          ],
                        ),
                      ),
                      QtyField(
                        value: _items[item] ?? 0,
                        step: item == SupplyItem.water || item == SupplyItem.rice ? 10 : 1,
                        onChanged: (n) => setState(() => _items[item] = n),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(onPressed: any && centre != null && !_saving ? _submit : null, child: ButtonLabel(Icons.volunteer_activism_rounded, t('Pledge'))),
        ),
      ),
    );
  }
}

class _CentreChoice extends StatelessWidget {
  final Centre centre;
  final int short;
  final bool selected;
  final VoidCallback onTap;
  const _CentreChoice({required this.centre, required this.short, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : K.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? K.accent : K.surfaceMid,
        borderRadius: BorderRadius.circular(99),
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 18, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Icon(centre.kind.icon, size: 20, color: K.accentInk),
                ),
                const SizedBox(width: 10),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      centre.name,
                      style: TextStyle(fontFamily: K.font, fontSize: 15, fontWeight: FontWeight.w700, color: fg),
                    ),
                    Text(
                      short == 0 ? t('All good') : t('{n} short', {'n': short}),
                      style: TextStyle(
                        fontFamily: K.font,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white70 : (short == 0 ? K.green : K.red),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
