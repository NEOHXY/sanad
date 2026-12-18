import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// "What's happening": Gemini sums up the verified, unexpired updates only.
/// Shown when the AI switch is on.
class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    final list = s.shareableBulletins;
    final sum = s.summary;
    final fresh = sum != null && sum.covers(s.eventId, list);
    final why = s.noAiReason;
    final lines = fresh ? sum.lines : const <String>[];
    return KCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const TintIcon(Icons.auto_awesome_rounded, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t("What's happening"), style: tt.titleMedium),
                    MetaLine([
                      t('{n} verified updates', {'n': list.length}),
                      if (lines.isNotEmpty) 'Gemini',
                    ]),
                  ],
                ),
              ),
              if (s.summing)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Text(t('Reading…'), style: metaStyle()),
                )
              else
                TextButton(onPressed: why == null ? s.sumUpUpdates : null, child: Text(lines.isEmpty ? t('Sum up') : t('Again'))),
            ],
          ),
          if (lines.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsetsDirectional.only(top: 8, start: 4, end: 10),
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(color: K.accent, shape: BoxShape.circle),
                    ),
                    Expanded(child: Text(l, style: tt.bodyMedium)),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Text(t('AI can be wrong. Read the updates below.'), style: metaStyle()),
          ],
          if (why != null || s.summaryError != null) ...[
            const SizedBox(height: 8),
            Text(why == 'No key' ? t('Add a key on the Me tab.') : t(why ?? s.summaryError!), style: metaStyle(color: ink(K.amber))),
          ],
        ],
      ),
    );
  }
}
