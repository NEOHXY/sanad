import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/store.dart';
import '../../domain/codes.dart';
import '../../domain/models.dart';
import '../../domain/rules.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../me/medical_page.dart';
import '../tips/tips_page.dart';

/// Emergency screen, after ResQCall: a big 999 button, who to ask for, and
/// the place in words a call taker can use. Every call goes through a short
/// countdown with Cancel, then hands off to the phone's own dialer. Sanad
/// never places the call itself.
class SosPage extends StatefulWidget {
  const SosPage({super.key});

  @override
  State<SosPage> createState() => _SosPageState();
}

class _SosPageState extends State<SosPage> {
  bool _finding = true;
  bool _texting = false;

  @override
  void initState() {
    super.initState();
    _locate();
  }

  Future<void> _locate() async {
    setState(() => _finding = true);
    await StoreScope.read(context).locate();
    if (mounted) setState(() => _finding = false);
  }

  void _call(EmergencyService s) => Navigator.push(context, MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => CallingPage(service: s)));

  Future<void> _sms() async {
    setState(() => _texting = true);
    await textMyPlace(StoreScope.read(context), t('I need help. I am not safe.'));
    if (mounted) setState(() => _texting = false);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final dim = tt.bodyMedium?.copyWith(color: Colors.white70);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: K.night,
        appBar: AppBar(
          foregroundColor: Colors.white,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          title: Text(t('Emergency'), style: tt.titleLarge?.copyWith(color: Colors.white)),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              Text(t('Get help now'), style: tt.headlineMedium?.copyWith(color: Colors.white)),
              const SizedBox(height: 20),
              Center(child: _HaloButton(onTap: () => _call(EmergencyService.general))),
              const SizedBox(height: 24),
              Text(t('Pick who you need'), style: tt.titleMedium?.copyWith(color: Colors.white)),
              const SizedBox(height: 10),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, s) in [EmergencyService.ambulance, EmergencyService.fire, EmergencyService.police].indexed) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        child: _ServiceCard(service: s, onTap: () => _call(s)),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(t('Only for real emergencies.'), style: dim),
              const SizedBox(height: 24),
              _PlaceCard(finding: _finding, onRetry: _locate),
              const SizedBox(height: 12),
              _BigButton(
                icon: Icons.sms_rounded,
                label: _texting ? t('Finding you...') : t('SMS my location'),
                color: K.nightCard,
                onTap: _texting ? null : _sms,
              ),
              const SizedBox(height: 12),
              const MedicalCard(),
              const SizedBox(height: 12),
              _BigButton(icon: Icons.medical_services_rounded, label: t('First aid'), color: K.nightCard, onTap: () => openTips(context, TipTopic.firstAid)),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Colors.white70, size: 18),
                  const SizedBox(width: 10),
                  Expanded(child: Text(t('Sanad does not replace 999 or Bomba.'), style: dim)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The big red 999 button with a soft glow, as in ResQCall.
class _HaloButton extends StatelessWidget {
  final VoidCallback onTap;
  const _HaloButton({required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: t('Call 999'),
    child: ExcludeSemantics(
      child: Container(
        width: 196,
        height: 196,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: lowPower.value ? null : [BoxShadow(color: K.red.withValues(alpha: 0.45), blurRadius: 48, spreadRadius: 6)],
        ),
        child: Material(
          color: K.red,
          shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 4)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  emergencyNumber,
                  style: TextStyle(fontFamily: K.font, fontSize: 54, height: 1, fontWeight: FontWeight.w700, letterSpacing: -1, color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  t('Call'),
                  style: const TextStyle(fontFamily: K.font, fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Ambulance, Fire and Rescue or Police: an icon and the name.
class _ServiceCard extends StatelessWidget {
  final EmergencyService service;
  final VoidCallback onTap;
  const _ServiceCard({required this.service, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: t(service.label),
    child: ExcludeSemantics(
      child: Material(
        color: K.nightCard,
        shape: RoundedRectangleBorder(
          borderRadius: K.rCard,
          side: const BorderSide(color: K.nightLine),
        ),
        child: InkWell(
          customBorder: const RoundedRectangleBorder(borderRadius: K.rCard),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: K.red.withValues(alpha: 0.18), shape: BoxShape.circle),
                  child: Icon(service.icon, color: const Color(0xFFFF8A80), size: 26),
                ),
                const SizedBox(height: 10),
                Text(
                  t(service.label),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: K.font, fontSize: 14.5, height: 1.2, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// "You are here": the Plus Code in big letters to read out, the nearest
/// relief centre, and the coordinates.
class _PlaceCard extends StatelessWidget {
  final bool finding;
  final VoidCallback onRetry;
  const _PlaceCard({required this.finding, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final gps = s.gps;
    final near = gps == null ? null : nearestPlace(s, gps);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: K.nightCard,
        borderRadius: K.rCard,
        border: Border.all(color: K.nightLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.my_location_rounded, color: Colors.white70, size: 18),
              const SizedBox(width: 8),
              Text(t('You are here'), style: tt.titleSmall?.copyWith(color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 10),
          if (gps == null) ...[
            Text(finding ? t('Finding you...') : t('Location is off'), style: tt.titleLarge?.copyWith(color: Colors.white)),
            if (!finding)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: const Color(0xFFFF8A80), padding: EdgeInsets.zero),
                onPressed: onRetry,
                child: Text(t('Try again')),
              ),
          ] else ...[
            // Codes read left to right in every language.
            Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(
                spacedPlusCode(plusCode(gps.$1, gps.$2)),
                style: const TextStyle(fontFamily: K.font, fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 1.5, color: Colors.white),
              ),
            ),
            const SizedBox(height: 4),
            Text(t('Read this code to the call taker.'), style: tt.bodySmall?.copyWith(color: Colors.white70)),
            if (near != null) ...[
              const SizedBox(height: 10),
              Text('${t('Near {place}', {'place': near.$1})} · ${distanceLabel(near.$2)}', style: tt.bodyLarge?.copyWith(color: Colors.white)),
            ],
            const SizedBox(height: 4),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text('${gps.$1.toStringAsFixed(5)}, ${gps.$2.toStringAsFixed(5)}', style: tt.bodySmall?.copyWith(color: Colors.white70)),
            ),
          ],
        ],
      ),
    );
  }
}

/// The nearest relief centre within 5 km, as a landmark: its name and
/// distance.
(String, double)? nearestPlace(AppStore s, (double, double) gps) {
  (String, double)? best;
  for (final c in s.ledger.centres) {
    final km = distanceKm(gps.$1, gps.$2, c.lat, c.lng);
    if (km <= 5 && (best == null || km < best.$2)) best = (c.name, km);
  }
  return best;
}

/// The calling screen, after ResQCall: rings around the service, a 3-second
/// countdown and a big Cancel, so a call never starts by mistake. At zero it
/// opens the dialer with 999 and closes.
class CallingPage extends StatefulWidget {
  final EmergencyService service;
  const CallingPage({super.key, required this.service});

  @override
  State<CallingPage> createState() => _CallingPageState();
}

class _CallingPageState extends State<CallingPage> with SingleTickerProviderStateMixin {
  static const _wait = 3;
  int _left = _wait;
  Timer? _timer;
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left <= 1) {
        _dial();
      } else {
        setState(() => _left--);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Still rings when the phone asks for less motion or in low power.
    if (MediaQuery.disableAnimationsOf(context) || lowPower.value) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  Future<void> _dial() async {
    _timer?.cancel();
    final store = StoreScope.read(context);
    final nav = Navigator.of(context);
    await store.logCall(widget.service);
    await launchUrl(Uri(scheme: 'tel', path: emergencyNumber));
    if (mounted) nav.pop();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final s = StoreScope.of(context);
    final gps = s.gps;
    final general = widget.service == EmergencyService.general;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: K.night,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              children: [
                Text(
                  t(widget.service.label),
                  textAlign: TextAlign.center,
                  style: tt.headlineMedium?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 6),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    t('Calling 999 in {n}', {'n': _left}),
                    textAlign: TextAlign.center,
                    style: tt.titleMedium?.copyWith(color: Colors.white70),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: AnimatedBuilder(
                      animation: _pulse,
                      builder: (context, _) => CustomPaint(
                        painter: _RingsPainter(_pulse.value),
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: const BoxDecoration(color: K.red, shape: BoxShape.circle),
                          child: Center(
                            child: Text(
                              '$_left',
                              style: const TextStyle(fontFamily: K.font, fontSize: 64, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (!general)
                  Text(
                    t('Ask for: {service}', {'service': t(widget.service.label)}),
                    textAlign: TextAlign.center,
                    style: tt.titleMedium?.copyWith(color: Colors.white),
                  ),
                if (gps != null) ...[
                  const SizedBox(height: 6),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(spacedPlusCode(plusCode(gps.$1, gps.$2)), style: tt.titleLarge?.copyWith(color: Colors.white, letterSpacing: 1.2)),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: K.red),
                    onPressed: _dial,
                    child: Text(t('Call now')),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 58),
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54, width: 1.5),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(t('Cancel')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Three soft red rings spreading out from the button.
class _RingsPainter extends CustomPainter {
  final double t;
  _RingsPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final base = size.shortestSide / 2;
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = K.red.withValues(alpha: 0.6 * (1 - p));
      canvas.drawCircle(c, base + 18 + p * 80, paint);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.t != t;
}

/// [message], then my place (with a map link) and my name, for an SMS.
String placeMessage(String message, (double, double)? gps, String? name) {
  final where = gps == null
      ? t('My location is not available.')
      : '${gps.$1.toStringAsFixed(5)}, ${gps.$2.toStringAsFixed(5)}\nhttps://www.openstreetmap.org/?mlat=${gps.$1.toStringAsFixed(5)}&mlon=${gps.$2.toStringAsFixed(5)}#map=17';
  return '$message\n$where${name == null ? '' : '\n- $name'}';
}

/// Opens the phone's SMS app with [message] and my place filled in. The
/// person picks who gets it and sends it; Sanad never sends by itself.
Future<void> textMyPlace(AppStore s, String message) async {
  await s.locate();
  await launchUrl(Uri(scheme: 'sms', queryParameters: {'body': placeMessage(message, s.gps, s.me?.name)}));
}

class _BigButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  const _BigButton({required this.icon, required this.label, required this.color, this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: StadiumBorder(side: BorderSide(color: color == K.red ? K.red : K.nightLine)),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: SizedBox(
        height: 64,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(fontFamily: K.font, fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
