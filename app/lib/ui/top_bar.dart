import 'package:flutter/material.dart';

import '../domain/models.dart';
import '../features/help/event_sheet.dart';
import '../l10n/strings.dart';
import 'theme.dart';
import 'widgets.dart';

/// The top of every main tab, as in the template's "Inbox": the page title
/// in regular weight on the start side, a round crisis button on the end,
/// and small tags under it for the crisis, the day, the connection and the
/// demo.
class TopBar extends StatelessWidget {
  final String? title;
  const TopBar({super.key, this.title});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: tt.headlineMedium),
              ),
              const SizedBox(width: 12),
              CrisisButton(event: s.event, onTap: () => showEventSheet(context)),
            ],
          ),
          const SizedBox(height: 10),
          InfoTags(event: s.event, now: s.now(), online: s.online, withName: true),
        ],
      ),
    );
  }
}

/// A round button with the crisis type's icon; opens the crisis list.
class CrisisButton extends StatelessWidget {
  final CrisisEvent? event;
  final VoidCallback onTap;
  final bool floating;
  const CrisisButton({super.key, required this.event, required this.onTap, this.floating = false});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: t('Switch crisis'),
    child: DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: floating ? K.shadow : null),
      child: Material(
        color: K.accent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(dimension: 46, child: Icon(event?.type.icon ?? Icons.add_rounded, size: 22, color: Colors.white)),
        ),
      ),
    ),
  );
}

/// The template's small tags under a title ("15.9% explored", "12°"): the
/// crisis and its day, online or offline, and "Demo". Over the map they are
/// white; on a page they are grey.
class InfoTags extends StatelessWidget {
  final CrisisEvent? event;
  final DateTime now;
  final bool? online;
  final bool withName;
  final bool floating;
  const InfoTags({super.key, required this.event, required this.now, required this.online, this.withName = false, this.floating = false});

  @override
  Widget build(BuildContext context) {
    final e = event;
    final day = e == null ? 0 : now.difference(e.startedAt).inDays + 1;
    final on = online ?? false;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _Tag(
          icon: e?.type.icon ?? Icons.add_rounded,
          color: K.accentInk,
          text: e == null
              ? t('Pick a crisis')
              : [
                  if (withName) e.name,
                  if (!withName) t(e.type.label),
                  t('Day {n}', {'n': day}),
                ].join(' · '),
          floating: floating,
          onTap: () => showEventSheet(context),
        ),
        _Tag(
          icon: online == false ? Icons.wifi_off_rounded : Icons.wifi_rounded,
          color: online == null ? K.outline : ink(on ? K.green : K.orange),
          text: online == null ? t('Checking') : (on ? t('Online') : t('Offline')),
          floating: floating,
        ),
        if (e?.demo ?? false) _Tag(icon: Icons.science_outlined, color: ink(K.amber), text: t('Demo'), floating: floating),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final bool floating;
  final VoidCallback? onTap;
  const _Tag({required this.icon, required this.color, required this.text, required this.floating, this.onTap});

  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 5, 10, 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: K.onSurface),
            ),
          ),
          if (onTap != null) ...[const SizedBox(width: 2), const Icon(Icons.expand_more_rounded, size: 16, color: K.onSurfaceVariant)],
        ],
      ),
    );
    return Semantics(
      button: onTap != null,
      label: onTap == null ? text : '${t('Switch crisis')}: $text',
      child: ExcludeSemantics(
        child: Material(
          color: floating ? Colors.white.withValues(alpha: 0.92) : K.surfaceMid,
          borderRadius: K.r12,
          child: InkWell(borderRadius: K.r12, onTap: onTap, child: body),
        ),
      ),
    );
  }
}
