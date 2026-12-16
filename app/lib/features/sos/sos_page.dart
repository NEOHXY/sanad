import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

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
    final s = StoreScope.read(context);
    setState(() => _finding = true);
    await s.locate();
    if (!mounted) return;
    setState(() => _finding = false);
    final p = s.gps;
    final where = p == null
        ? t('My location is not available.')
        : '${p.$1.toStringAsFixed(5)}, ${p.$2.toStringAsFixed(5)}\nhttps://www.openstreetmap.org/?mlat=${p.$1.toStringAsFixed(5)}&mlon=${p.$2.toStringAsFixed(5)}#map=17';
    final body = '${t('I need help. I am not safe.')}\n$where${s.me == null ? '' : '\n- ${s.me!.name}'}';
    await launchUrl(Uri(scheme: 'sms', queryParameters: {'body': body}));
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
                style: const TextStyle(fontFamily: 'Inter', fontSize: 17, fontWeight: FontWeight.w500, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
