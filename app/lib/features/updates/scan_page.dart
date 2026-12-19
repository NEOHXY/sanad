import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../data/store.dart';
import '../../domain/bulletins.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../supplies/donation_page.dart';

/// Scans Sanad codes with the camera, or from a photo of one. Keeps going so
/// a series of codes can be scanned one after another.
///
/// A pledge code opens that pledge, so the centre can take it in. With
/// [pickDonation], the page instead closes and returns the pledge's id.
class ScanPage extends StatefulWidget {
  final bool pickDonation;
  const ScanPage({super.key, this.pickDonation = false});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _camera = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  final _seen = <String>{};
  bool _busy = false;
  int _updates = 0;
  int _verified = 0;

  /// Requests and helpers that were new here, or newer than the copy here.
  final _requests = <String>{};
  final _helpers = <String>{};
  final _crises = <String>{};
  String? _status;
  bool _statusBad = false;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  Future<void> _handle(List<Barcode> codes) async {
    if (_busy) return;
    for (final code in codes) {
      final raw = code.rawValue;
      if (raw == null || _seen.contains(raw)) continue;
      _seen.add(raw);
      _busy = true;
      try {
        await _import(raw);
      } finally {
        _busy = false;
      }
    }
  }

  Future<void> _import(String raw) async {
    final s = StoreScope.read(context);
    final bundle = decodeBundle(raw, receivedAt: s.now());
    if (bundle == null) {
      setState(() {
        _status = t('Not a Sanad code');
        _statusBad = true;
      });
      return;
    }
    final r = await s.importBundle(bundle);
    if (!mounted) return;
    if (r.key != null) return _offerKey(s, r.key!);
    if (r.donations.isNotEmpty) {
      final id = r.donations.first.id;
      final nav = Navigator.of(context);
      if (widget.pickDonation) {
        nav.pop(id);
      } else {
        nav
          ..pop()
          ..push(MaterialPageRoute<void>(builder: (_) => DonationPage(donationId: id)));
      }
      return;
    }
    if (widget.pickDonation) {
      setState(() {
        _status = t('Not a pledge code');
        _statusBad = true;
      });
      return;
    }
    _updates += r.bulletins.length;
    _verified += r.verified;
    _requests.addAll(r.needs.map((n) => n.id));
    _helpers.addAll(r.offers.map((o) => o.id));
    _crises.addAll(r.events.map((e) => e.name));
    // Show the crisis the new updates belong to.
    final eventIds = r.bulletins.map((b) => b.eventId).toSet();
    if (eventIds.length == 1 && eventIds.first != s.eventId && s.events.containsKey(eventIds.first)) await s.selectEvent(eventIds.first);
    setState(() {
      _statusBad = r.bulletins.length > r.verified;
      _status = r.isEmpty ? t('Already on this phone') : _summary();
    });
  }

  String _summary() => [
    if (_updates > 0) t('{n} new updates', {'n': _updates}),
    if (_updates > _verified) t('{n} unverified', {'n': _updates - _verified}),
    if (_requests.isNotEmpty) t('{n} requests', {'n': _requests.length}),
    if (_helpers.isNotEmpty) t('{n} helpers', {'n': _helpers.length}),
    if (_crises.isNotEmpty) t('New crisis: {name}', {'name': listText(_crises)}),
  ].join(' · ');

  Future<void> _offerKey(AppStore s, SignKey key) async {
    await _camera.stop();
    if (!mounted) return;
    final event = s.events[key.eventId];
    final yes = await showModalBottomSheet<bool>(
      context: context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t('Coordinator key'), style: Theme.of(c).textTheme.headlineSmall),
              const SizedBox(height: 12),
              Text(key.isAdmin ? t('Event admin') : '${key.cert!.name} · ${key.cert!.org}', style: Theme.of(c).textTheme.titleMedium),
              Text(event?.name ?? '', style: Theme.of(c).textTheme.bodyMedium?.copyWith(color: K.onSurfaceVariant)),
              const SizedBox(height: 20),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('Sign for this crisis'))),
              const SizedBox(height: 8),
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('Not me'))),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (yes == true) {
      await s.addKey(key);
      await s.selectEvent(key.eventId);
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, t('You can sign bulletins now.'));
    } else {
      await _camera.start();
    }
  }

  Future<void> _fromPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    try {
      final r = await _camera.analyzeImage(file.path, formats: const [BarcodeFormat.qrCode]);
      if (!mounted) return;
      if (r == null || r.barcodes.isEmpty) {
        setState(() {
          _status = t('No code in that photo');
          _statusBad = true;
        });
        return;
      }
      await _handle(r.barcodes);
    } catch (_) {
      if (mounted) {
        setState(() {
          _status = t('No code in that photo');
          _statusBad = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: K.night,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _camera,
            onDetect: (capture) => _handle(capture.barcodes),
            errorBuilder: (context, error) => Center(
              // Narrower than the 260 frame below, so the words sit inside it.
              child: SizedBox(
                width: 212,
                child: Text(
                  t('Camera not available. Use a photo instead.'),
                  textAlign: TextAlign.center,
                  style: text.bodyLarge?.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
          // The frame to aim at.
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white, width: 3),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: t('Close'),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded, color: Colors.white),
                      ),
                      const SizedBox(width: 4),
                      Text(t('Scan'), style: text.titleLarge?.copyWith(color: Colors.white)),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: K.nightCard,
                    borderRadius: K.rCard,
                    border: Border.all(color: K.nightLine),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _status == null ? Icons.qr_code_scanner_rounded : (_statusBad ? Icons.gpp_maybe_rounded : Icons.check_circle_rounded),
                            color: _status == null ? Colors.white70 : (_statusBad ? K.orange : K.green),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(_status ?? t('Point at a Sanad code'), style: text.bodyLarge?.copyWith(color: Colors.white)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: K.nightLine),
                              ),
                              onPressed: _fromPhoto,
                              icon: const Icon(Icons.photo_library_rounded),
                              label: Text(t('From photo')),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: K.night),
                              onPressed: () => Navigator.pop(context),
                              child: Text(t('Done')),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
