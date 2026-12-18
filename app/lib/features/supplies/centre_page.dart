import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/rules.dart';
import '../../domain/supplies.dart';
import '../../l10n/strings.dart';
import '../../ui/map.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../help/cards.dart' show PlaceField, SegmentPill, StoreDistance, agoText;
import 'donation_page.dart';
import 'parts.dart';
import 'pledge_page.dart';

/// One relief centre: a map on top, then its stock with what it needs,
/// pledges on the way, and every stock change (the audit trail).
class CentrePage extends StatelessWidget {
  final String centreId;
  const CentrePage({super.key, required this.centreId});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final c = s.centres[centreId];
    if (c == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyNote(icon: Icons.search_off_rounded, title: t('Not found')),
      );
    }
    final tt = Theme.of(context).textTheme;
    final ledger = s.ledger;
    final gaps = ledger.gapsOf(c);
    final short = gaps.where((g) => g.short > 0).length;
    final coming = s.eventDonations.where((d) => d.centreId == c.id && d.status.isOpen).toList();
    final history = s.movesOf(c.id);
    final now = s.now();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        // See-through over the map; solid once the card scrolls under it, so
        // the back button and status bar never sit on top of text.
        backgroundColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.scrolledUnder) ? Colors.white : Colors.transparent),
        leading: Padding(
          padding: const EdgeInsets.all(4),
          child: RoundIconButton(icon: Icons.arrow_back_rounded, label: t('Back'), size: 48, onTap: () => Navigator.pop(context)),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 260,
            child: BaseMap(
              center: LatLng(c.lat, c.lng),
              zoom: 15.5,
              interactive: false,
              // The card below overlaps the map by 36.
              creditGap: 36,
              layers: [
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(c.lat, c.lng),
                      width: 40,
                      height: 40,
                      child: Pin(color: K.inverseSurface, icon: c.kind.icon, ring: true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -36),
            child: Container(
              decoration: const BoxDecoration(
                color: K.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
                boxShadow: [BoxShadow(color: Color(0x14151A14), blurRadius: 24, offset: Offset(0, -6))],
              ),
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            TintIcon(c.kind.icon, size: 36),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                t(c.kind.label),
                                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: K.accentInk),
                              ),
                            ),
                            if (short == 0)
                              StatusChip(label: t('All good'), icon: Icons.check_rounded, color: K.green)
                            else
                              StatusChip(label: t('{n} short', {'n': short}), icon: Icons.priority_high_rounded, color: K.red),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(c.name, style: tt.headlineMedium),
                        const SizedBox(height: 6),
                        MetaLine([distanceLabel(s.kmTo(c.lat, c.lng)), if (c.contact.isNotEmpty) c.contact], color: K.onSurfaceVariant),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: FilledButton(
                          onPressed: () => openPledge(context, centreId: c.id),
                          child: ButtonLabel(Icons.volunteer_activism_rounded, t('Pledge')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          onPressed: () => showReceive(context),
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                          label: Text(t('Receive')),
                        ),
                      ),
                    ],
                  ),
                  KSection(
                    t('Stock'),
                    trailing: TextButton.icon(
                      onPressed: () => _addItem(context, c, gaps.map((g) => g.item).toSet()),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: Text(t('Item')),
                    ),
                    children: [
                      if (gaps.isEmpty)
                        EmptyNote(icon: Icons.inventory_2_outlined, title: t('No stock counted yet'), body: t('Tap Item to add what the centre has.'))
                      else
                        KGroup(
                          children: [for (final g in gaps) StockRow(gap: g, onTap: () => showStockSheet(context, c, g.item))],
                        ),
                    ],
                  ),
                  if (coming.isNotEmpty) KSection(t('On the way'), children: [for (final d in coming) DonationCard(donation: d)]),
                  if (history.isNotEmpty)
                    KSection(
                      t('History'),
                      info: t('Every change to stock is kept, so counts can be checked.'),
                      children: [
                        KGroup(
                          children: [for (final m in history.take(15)) _MoveRow(move: m, now: now)],
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addItem(BuildContext context, Centre c, Set<SupplyItem> have) async {
    final left = SupplyItem.values.where((i) => !have.contains(i)).toList();
    if (left.isEmpty) return;
    final item = await showModalBottomSheet<SupplyItem>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
              child: Text(t('Add an item'), style: Theme.of(sheet).textTheme.headlineSmall),
            ),
            for (final i in left)
              ListTile(leading: TintIcon(i.icon, size: 40), title: Text(t(i.label)), subtitle: Text(t(i.unit)), onTap: () => Navigator.pop(sheet, i)),
          ],
        ),
      ),
    );
    if (item != null && context.mounted) showStockSheet(context, c, item, needFirst: true);
  }
}

class _MoveRow extends StatelessWidget {
  final StockMove move;
  final DateTime now;
  const _MoveRow({required this.move, required this.now});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final m = move;
    final up = m.delta > 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              '${up ? '+' : '−'}${m.delta.abs()}',
              style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: up ? K.green : K.orange),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${t(m.item.label)} · ${t(m.reason.label)}', style: tt.bodyLarge),
                MetaLine([m.byName, agoText(m.at, now)]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _StockMode { count, giveOut, need }

/// Change one item at a centre: a new count, some given out, or how much
/// the centre needs.
Future<void> showStockSheet(BuildContext context, Centre c, SupplyItem item, {bool needFirst = false}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _StockSheet(centre: c, item: item, start: needFirst ? _StockMode.need : _StockMode.count),
);

class _StockSheet extends StatefulWidget {
  final Centre centre;
  final SupplyItem item;
  final _StockMode start;
  const _StockSheet({required this.centre, required this.item, required this.start});

  @override
  State<_StockSheet> createState() => _StockSheetState();
}

class _StockSheetState extends State<_StockSheet> {
  late _StockMode _mode = widget.start;
  int? _qty;

  int _default(Gap g) => switch (_mode) {
    _StockMode.count => g.onHand,
    _StockMode.giveOut => 0,
    _StockMode.need => g.needed,
  };

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final c = s.centres[widget.centre.id] ?? widget.centre;
    final g = s.ledger.gap(c, widget.item);
    final qty = _qty ?? _default(g);
    final changed = switch (_mode) {
      _StockMode.count => qty != g.onHand,
      _StockMode.giveOut => qty > 0,
      _StockMode.need => qty != g.needed,
    };

    Future<void> save() async {
      switch (_mode) {
        case _StockMode.count:
          await s.countStock(c, widget.item, qty);
        case _StockMode.giveOut:
          await s.giveOut(c, widget.item, qty);
        case _StockMode.need:
          await s.setNeeded(c, widget.item, qty);
      }
      if (context.mounted) Navigator.pop(context);
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TintIcon(widget.item.icon, color: levelColor(g.level), size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t(widget.item.label), style: tt.headlineSmall),
                      MetaLine([c.name]),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _Fig(label: t('Here now'), value: qtyText(widget.item, g.onHand)),
                ),
                Expanded(
                  child: _Fig(label: t('Needed'), value: qtyText(widget.item, g.needed)),
                ),
                if (g.incoming > 0)
                  Expanded(
                    child: _Fig(label: t('On the way'), value: qtyText(widget.item, g.incoming)),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            SegmentPill<_StockMode>(
              items: [(_StockMode.count, t('New count'), null), (_StockMode.giveOut, t('Given out'), null), (_StockMode.need, t('Needed'), null)],
              value: _mode,
              onChanged: (m) => setState(() {
                _mode = m;
                _qty = null;
              }),
            ),
            const SizedBox(height: 18),
            Center(
              child: QtyField(
                value: qty,
                step: widget.item == SupplyItem.water || widget.item == SupplyItem.rice ? 10 : 1,
                max: _mode == _StockMode.giveOut ? g.onHand : null,
                onChanged: (n) => setState(() => _qty = n),
              ),
            ),
            const SizedBox(height: 6),
            Center(child: Text(t(widget.item.unit), style: metaStyle())),
            const SizedBox(height: 18),
            FilledButton(onPressed: changed ? save : null, child: Text(t('Save'))),
          ],
        ),
      ),
    );
  }
}

class _Fig extends StatelessWidget {
  final String label;
  final String value;
  const _Fig({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: metaStyle()),
      Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
    ],
  );
}

void openCentreForm(BuildContext context) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const CentreForm()));

/// A new relief centre: its name, who runs it, where it is, and who to ask.
class CentreForm extends StatefulWidget {
  const CentreForm({super.key});

  @override
  State<CentreForm> createState() => _CentreFormState();
}

class _CentreFormState extends State<CentreForm> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  CentreKind _kind = CentreKind.school;
  LatLng? _place;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final c = await StoreScope.read(context).addCentre(name: _name.text, kind: _kind, lat: _place!.latitude, lng: _place!.longitude, contact: _contact.text);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => CentrePage(centreId: c.id)));
  }

  @override
  Widget build(BuildContext context) {
    final ready = _name.text.trim().isNotEmpty && _place != null && !_saving;
    return Scaffold(
      appBar: AppBar(title: Text(t('New centre'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          FieldLabel(t('Name')),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(hintText: t('e.g. School hall')),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          FieldLabel(t('Run by')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in CentreKind.values)
                ChoiceChip(avatar: Icon(k.icon, size: 18), label: Text(t(k.label)), selected: _kind == k, onSelected: (_) => setState(() => _kind = k)),
            ],
          ),
          const SizedBox(height: 8),
          FieldLabel(t('Where')),
          PlaceField(onChanged: (p) => setState(() => _place = p)),
          const SizedBox(height: 8),
          FieldLabel(t('Who to ask (optional)')),
          TextField(
            controller: _contact,
            decoration: InputDecoration(hintText: t('e.g. Ask for Pn. Aminah')),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: ready ? _save : null, child: Text(t('Add centre'))),
        ],
      ),
    );
  }
}
