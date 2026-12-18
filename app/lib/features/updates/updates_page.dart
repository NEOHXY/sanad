import 'package:flutter/material.dart';

import '../../domain/bulletins.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/top_bar.dart';
import '../../ui/widgets.dart';
import '../help/cards.dart' show agoText;
import '../tips/tips_page.dart';
import 'bulletin_form.dart';
import 'key_sheet.dart';
import 'qr_share.dart';
import 'scan_page.dart';
import 'summary_card.dart';
import 'verify_sheet.dart';

/// "expires in 5 h" / "expired 1 h ago".
String expiryText(Bulletin b, DateTime now) {
  if (b.isExpired(now)) return t('expired {ago}', {'ago': agoText(b.expiresAt, now)});
  final m = b.expiresAt.difference(now).inMinutes;
  if (m < 60) return t('expires in {n} min', {'n': m < 1 ? 1 : m});
  final h = m ~/ 60;
  if (h < 48) return t('expires in {n} h', {'n': h});
  return t('expires in {n} d', {'n': h ~/ 24});
}

/// A soft tint for each kind of bulletin, as in the template's inbox rows.
/// Dark text passes 4.5:1 on each.
Color bulletinTint(BulletinCategory c) => switch (c) {
  BulletinCategory.roadClosed => const Color(0xFFF8E7DC),
  BulletinCategory.evacuate => const Color(0xFFFBE3E1),
  BulletinCategory.shelterOpen => const Color(0xFFE5F1DF),
  BulletinCategory.waterLevel => const Color(0xFFE0ECF8),
  BulletinCategory.aid => const Color(0xFFFBF0C9),
  BulletinCategory.warning => const Color(0xFFFCEBD2),
  BulletinCategory.other => const Color(0xFFECE8FB),
};

void openScan(BuildContext context) => Navigator.push(context, MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const ScanPage()));

/// The Updates tab: signed bulletins for the current crisis, shared and
/// received by QR code with no signal.
class UpdatesPage extends StatelessWidget {
  const UpdatesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final event = s.event;
    final key = s.myKey;
    final list = s.eventBulletins;
    final shareable = s.shareableBulletins;

    final actions = Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(onPressed: () => openScan(context), icon: const Icon(Icons.qr_code_scanner_rounded), label: Text(t('Scan'))),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: shareable.isEmpty ? null : () => showQr(context, frames: s.framesFor(shareable), title: t('{n} updates', {'n': shareable.length})),
            icon: const Icon(Icons.qr_code_2_rounded),
            label: Text(t('Share all')),
          ),
        ),
      ],
    );

    final tips = [SectionTitle(t('Safety tips')), const TipsRow()];

    return SafeArea(
      bottom: false,
      child: PageBody(
        children: [
          const TopBar(),
          Headline(t('Updates')),
          if (event == null) ...[
            EmptyNote(icon: Icons.campaign_outlined, title: t('No crisis yet'), body: t('Scan a Sanad code to get one.')),
            actions,
            ...tips,
          ] else ...[
            if (key != null) ...[
              FilledButton.icon(onPressed: () => showBulletinSheet(context), icon: const Icon(Icons.draw_rounded), label: Text(t('New bulletin'))),
              const SizedBox(height: 10),
            ],
            actions,
            if (s.aiOn && shareable.isNotEmpty) ...[const SizedBox(height: 12), const SummaryCard()],
            const SizedBox(height: 8),
            if (list.isEmpty)
              EmptyNote(icon: Icons.campaign_outlined, title: t('No updates yet'), body: t("Scan a coordinator's code to get them."))
            else
              for (final b in list) ...[const SizedBox(height: 12), BulletinCard(bulletin: b)],
            ...tips,
            const SizedBox(height: 16),
            Center(
              child: TextButton.icon(
                onPressed: () => showKeySheet(context),
                icon: Icon(key == null ? Icons.key_rounded : Icons.admin_panel_settings_rounded, size: 18),
                label: Text(key == null ? t('Coordinator? Use your key') : (key.isAdmin ? t('Event admin') : t('Your coordinator key'))),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One bulletin: the trust line first, then the title, the body, the area
/// and when it expires.
class BulletinCard extends StatefulWidget {
  final Bulletin bulletin;
  const BulletinCard({super.key, required this.bulletin});

  @override
  State<BulletinCard> createState() => _BulletinCardState();
}

class _BulletinCardState extends State<BulletinCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final b = widget.bulletin;
    final now = s.now();
    final trust = s.trustOf(b);
    final expired = b.isExpired(now);
    final bad = trust != null && !trust.ok;
    final text = Theme.of(context).textTheme;
    final color = bad ? K.red : (expired ? K.outline : K.green);

    // A bad one stays white with a red edge, so it never looks like the rest.
    final card = KCard(
      color: bad ? null : bulletinTint(b.category),
      borderColor: bad ? K.red.withValues(alpha: 0.45) : null,
      onTap: () => setState(() => _open = !_open),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrustLine(trust: trust, onTap: () => showVerifySheet(context, b)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(b.category.icon, size: 22, color: ink(color)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.title, style: text.titleMedium?.copyWith(color: bad ? K.onSurfaceVariant : null)),
                    const SizedBox(height: 4),
                    Text(
                      b.body,
                      maxLines: _open ? null : 2,
                      overflow: _open ? null : TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(color: K.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    MetaLine([if (b.area.isNotEmpty) b.area, agoText(b.createdAt, now), expiryText(b, now)], color: K.onSurfaceVariant),
                  ],
                ),
              ),
            ],
          ),
          if (s.canShare(b)) ...[
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 16)),
                onPressed: () => showQr(context, frames: s.framesFor([b]), title: b.title),
                icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                label: Text(t('Share by QR')),
              ),
            ),
          ],
        ],
      ),
    );
    return expired ? Opacity(opacity: 0.55, child: card) : card;
  }
}

/// "✓ Verified · Ketua Kampung" in green, or a red "Unverified — do not
/// forward". Tapping it shows the chain.
class TrustLine extends StatelessWidget {
  final Trust? trust;
  final VoidCallback? onTap;
  const TrustLine({super.key, required this.trust, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tr = trust;
    final (icon, color, label) = switch (tr) {
      null => (Icons.hourglass_bottom_rounded, K.outline, t('Checking')),
      _ when tr.ok => (Icons.verified_rounded, K.green, t('Verified by {name}', {'name': tr.byAdmin ? t('Event admin') : tr.who})),
      _ => (Icons.gpp_maybe_rounded, K.red, t('Unverified. Do not forward.')),
    };
    final bad = tr != null && !tr.ok;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 8, 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: bad ? 0.06 : 0.10),
            borderRadius: BorderRadius.circular(99),
            border: bad ? Border.all(color: K.red.withValues(alpha: 0.6)) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: ink(color)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: K.font, fontSize: 13, fontWeight: FontWeight.w600, color: ink(color)),
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.chevron_right_rounded, size: 18, color: ink(color)),
            ],
          ),
        ),
      ),
    );
  }
}
