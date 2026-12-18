import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// One short step, with an optional bold title (used for first aid).
class Tip {
  final String? title;
  final String text;
  const Tip(this.text, {this.title});
}

/// A link to read more: what it is, who published it, and where.
class TipLink {
  final String label;
  final String publisher;
  final String url;
  const TipLink(this.label, this.publisher, this.url);
}

enum TipTopic { flood, fire, firstAid }

/// The tips, built in the app so they work with no signal. Every step is
/// reworded from the linked page, read on 2026-12-19. The pages are from the
/// US (Ready.gov) and the UK (British Red Cross), as the Malaysian pages
/// could not be read then. TODO verify with Bomba and KKM.
List<Tip> tipsFor(TipTopic topic) => switch (topic) {
  TipTopic.flood => [
    Tip(t("Don't walk, swim or drive through flood water. Moving water can knock you down.")),
    Tip(t('Move to higher ground or a higher floor.')),
    Tip(t('Leave when you are told to.')),
    Tip(t('Turn off the power if it is safe to.')),
  ],
  TipTopic.fire => [
    Tip(t('Get out fast, then call 999.')),
    Tip(t('Crawl low under the smoke to the way out.')),
    Tip(t('If your clothes catch fire: stop, drop and roll. Cover your face with your hands.')),
  ],
  TipTopic.firstAid => [
    Tip(t('Cool it under cold running water for at least 20 minutes.'), title: t('Burns')),
    Tip(t('Press on the wound with whatever you have. Call 999. Keep pressing until help comes.'), title: t('Heavy bleeding')),
    Tip(t('Call 999. Push hard and fast in the middle of the chest, 2 pushes a second.'), title: t('Not breathing')),
    Tip(t('Turn them on their side and tilt the head back. Call 999.'), title: t('Not awake but breathing')),
  ],
};

const _readyGov = 'Ready.gov (US)';
const _redCross = 'British Red Cross (UK)';
const _rcBase = 'https://www.redcross.org.uk/first-aid/learn-first-aid';

List<TipLink> linksFor(TipTopic topic) => switch (topic) {
  TipTopic.flood => [
    TipLink(t('Flood safety'), _readyGov, 'https://www.ready.gov/floods'),
    TipLink(t('River levels'), 'Public Infobanjir (JPS)', 'https://publicinfobanjir.water.gov.my/'),
    TipLink(t('Weather warnings'), 'MET Malaysia', 'https://www.met.gov.my/'),
  ],
  TipTopic.fire => [TipLink(t('Home fires'), _readyGov, 'https://www.ready.gov/home-fires')],
  TipTopic.firstAid => [
    TipLink(t('Burns'), _redCross, '$_rcBase/burns'),
    TipLink(t('Heavy bleeding'), _redCross, '$_rcBase/bleeding-heavily'),
    TipLink(t('Not breathing'), _redCross, '$_rcBase/unresponsive-and-not-breathing'),
    TipLink(t('Not awake but breathing'), _redCross, '$_rcBase/unresponsive-and-breathing'),
  ],
};

String topicName(TipTopic topic) => switch (topic) {
  TipTopic.flood => t('Flood'),
  TipTopic.fire => t('Fire'),
  TipTopic.firstAid => t('First aid'),
};

IconData topicIcon(TipTopic topic) => switch (topic) {
  TipTopic.flood => Icons.flood_rounded,
  TipTopic.fire => Icons.local_fire_department_rounded,
  TipTopic.firstAid => Icons.medical_services_rounded,
};

void openTips(BuildContext context, [TipTopic topic = TipTopic.flood]) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => TipsPage(initial: topic)));

/// Safety tips for flood, fire and first aid. Works offline; the links need
/// a signal.
class TipsPage extends StatefulWidget {
  final TipTopic initial;
  const TipsPage({super.key, this.initial = TipTopic.flood});

  @override
  State<TipsPage> createState() => _TipsPageState();
}

class _TipsPageState extends State<TipsPage> {
  late TipTopic _topic = widget.initial;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final tips = tipsFor(_topic);
    return Scaffold(
      appBar: AppBar(title: Text(t('Safety tips'))),
      body: SafeArea(
        child: PageBody(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            ViewSwitch<TipTopic>(
              items: [for (final v in TipTopic.values) (v, topicName(v), null)],
              value: _topic,
              onChanged: (v) => setState(() => _topic = v),
            ),
            const SizedBox(height: 16),
            KPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      TintIcon(topicIcon(_topic), color: K.accent),
                      const SizedBox(width: 12),
                      Expanded(child: Text(topicName(_topic), style: tt.titleLarge)),
                    ],
                  ),
                  for (final (i, tip) in tips.indexed) _Step(n: i + 1, tip: tip),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.info_outline_rounded, size: 18, color: K.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(t('Reminders only. In danger, call 999.'), style: tt.bodyMedium?.copyWith(color: K.onSurfaceVariant)),
                ),
              ],
            ),
            SectionTitle(t('Links')),
            for (final l in linksFor(_topic)) ...[_LinkRow(link: l), const SizedBox(height: 8)],
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final int n;
  final Tip tip;
  const _Step({required this.n, required this.tip});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: K.accentSoft, shape: BoxShape.circle),
            child: Text('$n', style: tt.labelLarge?.copyWith(color: K.accentInk)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (tip.title != null) Text(tip.title!, style: tt.titleMedium),
                Text(tip.text, style: tt.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A link with who published it under it; opens in the browser.
class _LinkRow extends StatelessWidget {
  final TipLink link;
  const _LinkRow({required this.link});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Material(
      color: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: K.rRow),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => launchUrl(Uri.parse(link.url), mode: LaunchMode.externalApplication),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(link.label, style: tt.bodyLarge),
                    Text(link.publisher, style: tt.bodySmall?.copyWith(color: K.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.open_in_new_rounded, size: 20, color: K.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three tiles that open the tips at a topic: on Updates.
class TipsRow extends StatelessWidget {
  const TipsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        for (final (i, v) in TipTopic.values.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Material(
              color: Colors.white,
              borderRadius: K.rCard,
              child: InkWell(
                borderRadius: K.rCard,
                onTap: () => openTips(context, v),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                  child: Column(
                    children: [
                      TintIcon(topicIcon(v), color: K.accent),
                      const SizedBox(height: 8),
                      Text(topicName(v), textAlign: TextAlign.center, style: tt.labelLarge),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
