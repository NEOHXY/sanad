import 'package:flutter/material.dart';

import '../domain/models.dart';
import '../l10n/strings.dart';
import 'theme.dart';

// Shared building blocks from DESIGN.md section 2.3.

/// When on, screens drop blur, gradients and animation (DESIGN.md 3.3).
final lowPower = ValueNotifier<bool>(false);

/// The pale sky wash behind every main tab. Plain page colour in low-power mode.
class SkyBackground extends StatelessWidget {
  final Widget child;
  const SkyBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: lowPower,
    builder: (context, low, _) => low
        ? ColoredBox(color: K.surface, child: child)
        : DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [K.skyTop, K.skyMid, K.surface],
                stops: [0, 0.32, 0.62],
              ),
            ),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: RadialGradient(center: Alignment(1.1, -0.85), radius: 0.9, colors: [Color(0x40A9D2F6), Color(0x00A9D2F6)]),
              ),
              child: child,
            ),
          ),
  );
}

/// Frosted white card: radius 22, hairline white edge, soft wide shadow.
class KCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  const KCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.borderColor, this.onTap});

  @override
  Widget build(BuildContext context) {
    final frosted = color == null;
    final edge = borderColor ?? (frosted ? K.glassEdge : null);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: K.rCard, boxShadow: frosted ? K.shadow : null),
      child: Material(
        color: color ?? K.glass,
        shape: RoundedRectangleBorder(
          borderRadius: K.rCard,
          side: edge == null ? BorderSide.none : BorderSide(color: edge),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// A titled block: small grey heading, optional "i" and right-hand action.
class KSection extends StatelessWidget {
  final String title;
  final String? info;
  final Widget? trailing;
  final List<Widget> children;
  final bool first;
  const KSection(this.title, {super.key, this.info, this.trailing, required this.children, this.first = false});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsetsDirectional.only(top: first ? 0 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 34),
            child: Row(
              children: [
                const SizedBox(width: 4),
                Flexible(
                  child: Text(title, style: tt.titleSmall?.copyWith(color: K.secondary)),
                ),
                if (info != null) InfoButton(title: title, message: info!),
                const Spacer(),
                ?trailing,
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (final (i, c) in children.indexed) ...[if (i > 0) const SizedBox(height: 12), c],
        ],
      ),
    );
  }
}

/// A small grey heading for lists, with an optional right-hand action.
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(top: 24, bottom: 8, start: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: K.secondary)),
        ),
        ?trailing,
      ],
    ),
  );
}

/// One card holding a list, rows split by hairlines indented 16 px.
class KGroup extends StatelessWidget {
  final String? title;
  final String? badge;
  final String? note;
  final List<Widget> children;
  const KGroup({super.key, this.title, this.badge, this.note, required this.children});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return KCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 6),
              child: Row(
                children: [
                  Flexible(
                    child: Text(title!, style: tt.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  if (badge != null) ...[const SizedBox(width: 8), Pill(badge!, color: K.navy, filled: true)],
                  const Spacer(),
                  if (note != null) Text(note!, style: monoCaps()),
                ],
              ),
            ),
          for (final (i, c) in children.indexed) ...[if (i > 0) const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: K.surfaceHigh), c],
        ],
      ),
    );
  }
}

/// Small spaced monospace capitals for labels, times and units.
TextStyle monoCaps({Color color = K.outline, double size = 11}) =>
    TextStyle(fontFamily: 'monospace', fontSize: size, letterSpacing: 1.2, height: 1.3, color: color);

/// "350 M · 12 MIN AGO" style text.
class MonoLine extends StatelessWidget {
  final List<String> parts;
  final Color color;
  const MonoLine(this.parts, {super.key, this.color = K.outline});
  @override
  Widget build(BuildContext context) => Text(
    // Non-breaking spaces inside each part, so a line wraps only between parts.
    parts.where((p) => p.isNotEmpty).map((p) => p.replaceAll(' ', '\u00A0')).join(' · ').toUpperCase(),
    style: monoCaps(color: color),
  );
}

/// A big light number with its unit in grey ("12/40").
class BigNumber extends StatelessWidget {
  final String value;
  final String? unit;
  final double size;
  final Color color;
  const BigNumber(this.value, {super.key, this.unit, this.size = 32, this.color = K.onSurface});

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: value,
          style: TextStyle(fontSize: size, height: 1.1, fontWeight: FontWeight.w400, letterSpacing: -1.2, color: color),
        ),
        if (unit != null)
          TextSpan(
            text: unit,
            style: TextStyle(fontSize: size * 0.55, fontWeight: FontWeight.w400, color: K.outline),
          ),
      ],
    ),
  );
}

/// One figure in a 2-column grid.
class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String? unit;
  final String? caption;
  final IconData icon;
  final Color valueColor;
  final VoidCallback? onTap;
  const StatTile({super.key, required this.label, required this.value, required this.icon, this.unit, this.caption, this.valueColor = K.onSurface, this.onTap});

  @override
  Widget build(BuildContext context) => KCard(
    onTap: onTap,
    padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label.toUpperCase(), style: monoCaps())),
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(color: K.surfaceMid, shape: BoxShape.circle),
              child: Icon(icon, size: 17, color: K.onSurface),
            ),
          ],
        ),
        const SizedBox(height: 8),
        BigNumber(value, unit: unit, color: valueColor),
        if (caption != null) ...[const SizedBox(height: 4), Text(caption!.toUpperCase(), style: monoCaps(size: 10))],
      ],
    ),
  );
}

class StatGrid extends StatelessWidget {
  final List<Widget> tiles;
  const StatGrid(this.tiles, {super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < tiles.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: tiles[i]),
              const SizedBox(width: 10),
              Expanded(child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox()),
            ],
          ),
        ),
      ],
    ],
  );
}

/// Small rounded label.
class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  final IconData? icon;
  const Pill(this.text, {super.key, required this.color, this.filled = false, this.icon});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: filled ? color : color.withValues(alpha: 0.10), borderRadius: const BorderRadius.all(Radius.circular(99))),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 14, color: filled ? Colors.white : color), const SizedBox(width: 4)],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w600, height: 16 / 12, color: filled ? Colors.white : color),
          ),
        ),
      ],
    ),
  );
}

/// A status always shows colour, icon and word together.
class StatusChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const StatusChip({super.key, required this.label, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) => Pill(label, color: color, icon: icon);
}

/// An icon on a soft tint of its colour.
class TintIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const TintIcon(this.icon, {super.key, this.color = K.navy, this.size = 44});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(size * 0.32)),
    child: Icon(icon, color: color, size: size * 0.5),
  );
}

/// White circle with a hairline edge, for secondary actions.
class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final double size;
  const RoundIconButton({super.key, required this.icon, required this.label, this.onTap, this.color = K.onSurface, this.size = 52});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: Colors.white,
      shape: CircleBorder(side: BorderSide(color: K.outlineVariant.withValues(alpha: 0.7))),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: color, size: size * 0.44),
        ),
      ),
    ),
  );
}

/// The "i" button: opens a sheet with the details.
class InfoButton extends StatelessWidget {
  final String title;
  final String message;
  const InfoButton({super.key, required this.title, required this.message});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: t('More info'),
    visualDensity: VisualDensity.compact,
    icon: const Icon(Icons.info_outline_rounded, size: 18, color: K.outline),
    onPressed: () => showInfoSheet(context, title, message),
  );
}

Future<void> showInfoSheet(BuildContext context, String title, String message) => showModalBottomSheet(
  context: context,
  builder: (context) => SafeArea(
    child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Text(message, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: K.onSurfaceVariant)),
        ],
      ),
    ),
  ),
);

/// Page content: 16 px sides, capped at 760 px wide.
class PageBody extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final ScrollController? controller;
  const PageBody({super.key, required this.children, this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 120), this.controller});

  @override
  Widget build(BuildContext context) => ListView(
    controller: controller,
    padding: padding,
    children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    ],
  );
}

/// A big light question headline.
class Headline extends StatelessWidget {
  final String text;
  const Headline(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(top: 12, bottom: 16, start: 2),
    child: Text(text, style: Theme.of(context).textTheme.headlineMedium),
  );
}

class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(top: 22, bottom: 10, start: 2),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

/// A centred icon and one line, for empty lists.
class EmptyNote extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;
  const EmptyNote({super.key, required this.icon, required this.title, this.body, this.action});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 40, color: K.outline),
        const SizedBox(height: 12),
        Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
        if (body != null) ...[const SizedBox(height: 6), Text(body!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall)],
        if (action != null) ...[const SizedBox(height: 16), action!],
      ],
    ),
  );
}

/// The Sanad mark: a navy rounded square.
class SanadMark extends StatelessWidget {
  final double size;
  const SanadMark({super.key, this.size = 32});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: K.navy, borderRadius: BorderRadius.circular(size * 0.3)),
    child: Icon(Icons.volunteer_activism_rounded, color: Colors.white, size: size * 0.56),
  );
}

/// Logo and wordmark at the top left, actions at the top right.
class AppHeader extends StatelessWidget {
  final List<Widget> actions;
  const AppHeader({super.key, this.actions = const []});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: Row(
      children: [
        const SanadMark(size: 28),
        const SizedBox(width: 10),
        Text('SANAD', style: Theme.of(context).textTheme.titleSmall?.copyWith(letterSpacing: 3.2, fontWeight: FontWeight.w600)),
        const Spacer(),
        ...actions,
      ],
    ),
  );
}

/// "Online" / "Offline" / "Offline · 12 to share", in mono capitals.
class ConnectionPill extends StatelessWidget {
  final bool? online;
  final int toShare;
  const ConnectionPill({super.key, required this.online, this.toShare = 0});

  @override
  Widget build(BuildContext context) {
    final on = online ?? false;
    final text = [
      online == null ? t('Checking') : (on ? t('Online') : t('Offline')),
      if (toShare > 0) t('{n} to share', {'n': toShare}),
    ].join(' · ');
    return Semantics(
      label: text,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: K.glass,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: K.glassEdge),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(shape: BoxShape.circle, color: online == null ? K.outline : (on ? K.green : K.orange)),
            ),
            const SizedBox(width: 6),
            Text(text.toUpperCase(), style: monoCaps(color: K.onSurfaceVariant, size: 10)),
          ],
        ),
      ),
    );
  }
}

/// The crisis chip at the top of every tab: "Flood · Melaka · Day 2 ▾".
class EventChip extends StatelessWidget {
  final CrisisEvent? event;
  final VoidCallback onTap;
  final DateTime now;
  const EventChip({super.key, required this.event, required this.onTap, required this.now});

  @override
  Widget build(BuildContext context) {
    final e = event;
    final day = e == null ? 0 : now.difference(e.startedAt).inDays + 1;
    final text = e == null ? t('Pick a crisis') : e.name;
    final sub = e == null
        ? null
        : [
            t(e.type.label),
            t('Day {n}', {'n': day}),
          ].join(' · ');
    return Semantics(
      button: true,
      label: t('Switch crisis'),
      child: Material(
        color: K.glass,
        shape: StadiumBorder(side: BorderSide(color: K.outlineVariant.withValues(alpha: 0.7))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 12, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(color: K.navySoft, shape: BoxShape.circle),
                  child: Icon(e?.type.icon ?? Icons.add_rounded, size: 18, color: K.navy),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                      if (sub != null) Text(sub.toUpperCase(), style: monoCaps(size: 10)),
                    ],
                  ),
                ),
                if (e?.demo ?? false) ...[const SizedBox(width: 8), Pill(t('Demo'), color: K.amber)],
                const SizedBox(width: 4),
                const Icon(Icons.expand_more_rounded, size: 20, color: K.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void toast(BuildContext context, String text) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 3)));
}
