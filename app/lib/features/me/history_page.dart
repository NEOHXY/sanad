import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../../domain/rules.dart';
import '../../l10n/strings.dart';
import '../../ui/ref_tag.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import '../help/cards.dart';
import '../help/need_detail.dart';

void openHistory(BuildContext context) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const HistoryPage()));

/// Everything I asked for, helped with, offered and called, newest first,
/// each with a reference code to read out or quote.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final items = myHistory(needs: s.needs.values, offers: s.offers.values, calls: s.calls.values, meId: s.me?.id);
    return Scaffold(
      appBar: AppBar(title: Text(t('History'))),
      body: SafeArea(
        child: items.isEmpty
            ? EmptyNote(icon: Icons.receipt_long_rounded, title: t('Nothing here yet'), body: t('Your requests, help and calls show here.'))
            : PageBody(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  for (final i in items) ...[_HistoryRow(item: i), const SizedBox(height: 10)],
                ],
              ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final HistoryItem item;
  const _HistoryRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final now = s.now();
    final need = item.need;
    final (IconData icon, Color color, String kind) = switch (item.kind) {
      HistoryKind.asked => (Icons.campaign_rounded, K.accent, t('You asked')),
      HistoryKind.helped => (Icons.volunteer_activism_rounded, K.green, t('You helped')),
      HistoryKind.offered => (Icons.handshake_rounded, K.blue, t('You offered')),
      HistoryKind.called => (Icons.call_rounded, K.accent, t('You called {number}', {'number': emergencyNumber})),
    };
    final main = switch (item.kind) {
      HistoryKind.asked || HistoryKind.helped => needTitle(need!),
      HistoryKind.offered => listText(item.offer!.capabilities.map((c) => t(c.label))),
      HistoryKind.called => t(item.call!.service.label),
    };
    return Material(
      color: K.surfaceLow,
      borderRadius: K.rCard,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: need == null ? null : () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => NeedDetail(needId: need.id))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TintIcon(icon, color: color, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MetaLine([kind, agoText(item.at, now)]),
                    const SizedBox(height: 2),
                    Text(main, style: tt.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (need != null) Pill(t(need.status.label), color: statusColor(need.status)),
                        RefTag(item.id),
                      ],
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
