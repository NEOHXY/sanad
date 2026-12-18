import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../domain/supplies.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../help/cards.dart' show agoText;
import '../updates/qr_share.dart';
import '../updates/scan_page.dart';
import 'parts.dart';

/// One pledge or transfer: its receipt code (as a QR and as six letters),
/// what is in it, its steps, and the next step.
class DonationPage extends StatelessWidget {
  final String donationId;
  const DonationPage({super.key, required this.donationId});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final d = s.donations[donationId];
    if (d == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyNote(icon: Icons.search_off_rounded, title: t('Not found')),
      );
    }
    final tt = Theme.of(context).textTheme;
    final now = s.now();
    final color = donationColor(d.status);
    final to = s.centres[d.centreId];
    final from = d.fromCentreId == null ? null : s.centres[d.fromCentreId];
    final got = d.status == DonationStatus.received;

    return Scaffold(
      appBar: AppBar(title: Text(d.isTransfer ? t('Transfer') : t('Pledge'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Row(
            children: [
              StatusChip(label: t(d.status.label), icon: d.status.icon, color: color),
              const Spacer(),
              MetaLine([agoText(d.createdAt, now)]),
            ],
          ),
          const SizedBox(height: 14),
          Text(t('To {place}', {'place': to?.name ?? t('Unknown centre')}), style: tt.headlineMedium),
          const SizedBox(height: 4),
          MetaLine([
            if (from != null) t('From {place}', {'place': from.name}) else t('From {name}', {'name': d.donorName}),
          ], color: K.onSurfaceVariant),
          const SizedBox(height: 18),
          if (d.status.isOpen) ...[_CodeCard(donation: d), const SizedBox(height: 14)],
          KGroup(
            children: [
              for (final e in d.items.entries)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: [
                      TintIcon(e.key.icon, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(t(e.key.label), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
                      ),
                      if (got && (d.received[e.key] ?? 0) != e.value)
                        Text(
                          t('{got} of {n}', {'got': d.received[e.key] ?? 0, 'n': qtyText(e.key, e.value)}),
                          style: tt.titleMedium?.copyWith(color: K.orange, fontWeight: FontWeight.w500),
                        )
                      else
                        Text(qtyText(e.key, e.value), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          KCard(
            child: _Steps(donation: d, now: now),
          ),
          const SizedBox(height: 20),
          if (d.status == DonationStatus.pledged) ...[
            FilledButton(
              onPressed: () async {
                await s.setOnTheWay(d);
                if (context.mounted) toast(context, t('Marked on the way.'));
              },
              child: ButtonLabel(Icons.local_shipping_rounded, t('On my way')),
            ),
            const SizedBox(height: 10),
          ],
          if (d.status.isOpen) ...[
            OutlinedButton.icon(
              onPressed: () => showReceive(context, expect: d),
              icon: const Icon(Icons.inventory_rounded),
              label: Text(t('Receive at the centre')),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () async {
                final yes = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: Text(t('Cancel this?')),
                    content: Text(
                      d.isTransfer && d.status == DonationStatus.inTransit
                          ? t('The goods go back into stock at {place}.', {'place': from?.name ?? ''})
                          : t('The centre will stop counting on it.'),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('Keep'))),
                      TextButton(onPressed: () => Navigator.pop(c, true), child: Text(t('Cancel it'))),
                    ],
                  ),
                );
                if (yes == true) await s.cancelDonation(d);
              },
              child: Text(t('Cancel'), style: const TextStyle(color: K.red)),
            ),
          ],
        ],
      ),
    );
  }
}

/// The receipt code: a QR to scan at the centre, and the same code as six
/// letters to read out or type.
class _CodeCard extends StatelessWidget {
  final Donation donation;
  const _CodeCard({required this.donation});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final qr = s.donationCode(donation);
    return KCard(
      onTap: () => showQr(context, frames: [qr], title: t('Receipt code')),
      child: Column(
        children: [
          QrImageView(
            data: qr,
            size: 200,
            errorCorrectionLevel: QrErrorCorrectLevel.M,
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: K.onSurface),
            dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: K.onSurface),
          ),
          const SizedBox(height: 10),
          Text(showCode(donation.code), style: tt.headlineMedium?.copyWith(letterSpacing: 4)),
          const SizedBox(height: 4),
          Text(t('Show this at the centre'), style: metaStyle(color: K.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  final Donation donation;
  final DateTime now;
  const _Steps({required this.donation, required this.now});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final d = donation;
    final path = d.status == DonationStatus.cancelled
        ? [...d.history.map((h) => h.status)]
        : const [DonationStatus.pledged, DonationStatus.inTransit, DonationStatus.received];
    return Column(
      children: [
        for (final (i, st) in path.indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          Builder(
            builder: (context) {
              DonationStep? step;
              for (final h in d.history) {
                if (h.status == st) step = h;
              }
              final done = step != null;
              final color = done ? donationColor(st) : K.outline;
              return Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: done ? color : K.surfaceMid, shape: BoxShape.circle),
                    child: Icon(done ? st.icon : Icons.circle_outlined, size: 17, color: done ? Colors.white : K.outline),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t(st.label),
                      style: tt.titleMedium?.copyWith(color: done ? K.onSurface : K.outline, fontWeight: FontWeight.w500),
                    ),
                  ),
                  if (step != null) MetaLine([step.byName, agoText(step.at, now)]),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Take in a delivery: check its code (typed or scanned), then confirm what
/// arrived. With [expect], the code must be that donation's.
Future<void> showReceive(BuildContext context, {Donation? expect}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _ReceiveSheet(expect: expect),
);

class _ReceiveSheet extends StatefulWidget {
  final Donation? expect;
  const _ReceiveSheet({this.expect});

  @override
  State<_ReceiveSheet> createState() => _ReceiveSheetState();
}

class _ReceiveSheetState extends State<_ReceiveSheet> {
  final _code = TextEditingController();
  String? _error;
  Donation? _found;
  final _got = <SupplyItem, int>{};
  bool _saving = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _accept(Donation? d) {
    final s = StoreScope.read(context);
    setState(() {
      if (d == null) {
        _error = t('No open pledge with this code');
      } else if (widget.expect != null && d.id != widget.expect!.id) {
        _error = t('This code is for another pledge');
      } else if (!d.status.isOpen) {
        _error = t('Already {status}', {'status': t(d.status.label).toLowerCase()});
      } else {
        _error = null;
        _found = s.donations[d.id] ?? d;
        _got
          ..clear()
          ..addAll(_found!.items);
      }
    });
  }

  Future<void> _scan() async {
    final id = await Navigator.push<String>(context, MaterialPageRoute(fullscreenDialog: true, builder: (_) => const ScanPage(pickDonation: true)));
    if (!mounted || id == null) return;
    _accept(StoreScope.read(context).donations[id]);
  }

  Future<void> _receive() async {
    final s = StoreScope.read(context);
    final d = _found!;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final ok = await s.receiveDonation(d, _got);
    nav.pop();
    toastOn(messenger, ok ? t('Added to {place}', {'place': s.centres[d.centreId]?.name ?? ''}) : t('Already received'));
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final d = _found;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: d == null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(t('Receive a delivery'), style: tt.headlineSmall),
                  const SizedBox(height: 6),
                  Text(t('Scan the code on the giver\'s phone, or type its six letters.'), style: tt.bodyMedium?.copyWith(color: K.onSurfaceVariant)),
                  const SizedBox(height: 18),
                  FilledButton(onPressed: _scan, child: ButtonLabel(Icons.qr_code_scanner_rounded, t('Scan code'))),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _code,
                    textAlign: TextAlign.center,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    inputFormatters: [LengthLimitingTextInputFormatter(7), _Upper()],
                    style: tt.headlineSmall?.copyWith(letterSpacing: 4),
                    decoration: InputDecoration(hintText: 'K7P 4QX', errorText: _error),
                    onChanged: (_) => setState(() => _error = null),
                    onSubmitted: (v) => _accept(s.donationByCode(v)),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: normaliseCode(_code.text).length == 6 ? () => _accept(s.donationByCode(_code.text)) : null,
                    child: Text(t('Check code')),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const TintIcon(Icons.verified_rounded, color: K.green, size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t('Code matches'), style: tt.headlineSmall),
                            MetaLine([
                              d.donorName,
                              t('to {place}', {'place': s.centres[d.centreId]?.name ?? ''}),
                            ]),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(t('What arrived?'), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  for (final e in d.items.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          TintIcon(e.key.icon, size: 40),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t(e.key.label), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
                                Text(t('{n} pledged', {'n': qtyText(e.key, e.value)}), style: metaStyle()),
                              ],
                            ),
                          ),
                          QtyField(value: _got[e.key] ?? 0, max: e.value, step: e.value >= 50 ? 10 : 1, onChanged: (n) => setState(() => _got[e.key] = n)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _saving || !_got.values.any((n) => n > 0) ? null : _receive,
                    child: ButtonLabel(Icons.inventory_rounded, t('Received')),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Confirm a suggested move: how much to send. The goods leave the first
/// centre's stock now and show as on the way.
Future<void> showSendSheet(BuildContext context, Transfer tr) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _SendSheet(transfer: tr),
);

class _SendSheet extends StatefulWidget {
  final Transfer transfer;
  const _SendSheet({required this.transfer});

  @override
  State<_SendSheet> createState() => _SendSheetState();
}

class _SendSheetState extends State<_SendSheet> {
  late int _qty = widget.transfer.qty;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final m = widget.transfer;
    final max = StoreScope.of(context).ledger.onHand(m.from.id, m.item);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TintIcon(m.item.icon, color: K.blue, size: 44),
                const SizedBox(width: 12),
                Expanded(child: Text(t('Send {item}', {'item': t(m.item.label).toLowerCase()}), style: tt.headlineSmall)),
              ],
            ),
            const SizedBox(height: 8),
            MetaLine([
              t('From {place}', {'place': m.from.name}),
              t('to {place}', {'place': m.to.name}),
            ], color: K.onSurfaceVariant),
            const SizedBox(height: 20),
            Center(
              child: QtyField(value: _qty, max: max, step: 10, onChanged: (n) => setState(() => _qty = n)),
            ),
            const SizedBox(height: 4),
            Center(child: Text(t(m.item.unit), style: metaStyle())),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _qty <= 0 || _saving
                  ? null
                  : () async {
                      setState(() => _saving = true);
                      final s = StoreScope.read(context);
                      final nav = Navigator.of(context);
                      final d = await s.startTransfer(m, qty: _qty);
                      nav
                        ..pop()
                        ..push(MaterialPageRoute<void>(builder: (_) => DonationPage(donationId: d.id)));
                    },
              child: ButtonLabel(Icons.local_shipping_rounded, t('Send now')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows typed codes in capitals, like the code on the giver's screen.
class _Upper extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) => next.copyWith(text: next.text.toUpperCase());
}
