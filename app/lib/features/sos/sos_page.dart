import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/store.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// Emergency screen: a dark header and big buttons that hand off to the
/// phone's own dialer and SMS app. Sanad never places the call itself.
class SosPage extends StatefulWidget {
  const SosPage({super.key});

  @override
  State<SosPage> createState() => _SosPageState();
}

class _SosPageState extends State<SosPage> {
  bool _finding = false;

  Future<void> _call() => launchUrl(Uri(scheme: 'tel', path: '999'));

  Future<void> _sms() async {
    setState(() => _finding = true);
    await textMyPlace(StoreScope.read(context), t('I need help. I am not safe.'));
    if (mounted) setState(() => _finding = false);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Text(t('Get help now'), style: tt.headlineMedium?.copyWith(color: Colors.white)),
              const SizedBox(height: 24),
              _BigButton(icon: Icons.call_rounded, label: t('Call 999'), color: K.red, onTap: _call),
              const SizedBox(height: 12),
              _BigButton(
                icon: Icons.sms_rounded,
                label: _finding ? t('Finding you...') : t('Send my location by SMS'),
                color: K.nightCard,
                onTap: _finding ? null : _sms,
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: K.nightCard,
                  borderRadius: K.r16,
                  border: Border.all(color: K.nightLine),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: Colors.white70, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(t('Sanad does not replace 999 or Bomba.'), style: tt.bodyMedium?.copyWith(color: Colors.white70)),
                    ),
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
                style: const TextStyle(fontFamily: K.font, fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
