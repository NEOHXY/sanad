import 'package:flutter/material.dart';

import '../features/help/event_sheet.dart';
import 'widgets.dart';

/// Logo, connection pill and the crisis chip: the top of every main tab.
class TopBar extends StatelessWidget {
  const TopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppHeader(actions: [ConnectionPill(online: s.online)]),
        const SizedBox(height: 10),
        EventChip(event: s.event, now: s.now(), onTap: () => showEventSheet(context)),
      ],
    );
  }
}
