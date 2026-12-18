import 'package:flutter/material.dart';

import '../features/help/event_sheet.dart';
import 'widgets.dart';

/// The top of every main tab, as in the template: the crisis in a white pill
/// on the start side, the connection in a round white button on the end.
class TopBar extends StatelessWidget {
  const TopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: EventChip(event: s.event, now: s.now(), floating: true, onTap: () => showEventSheet(context)),
          ),
        ),
        const SizedBox(width: 8),
        ConnectionPill(online: s.online, floating: true, compact: true),
      ],
    );
  }
}
