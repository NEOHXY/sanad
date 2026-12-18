import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/models.dart';
import '../l10n/strings.dart';
import 'theme.dart';

// Shared building blocks from DESIGN.md section 2.3.

/// Low power: Help shows the list only, with no map to draw or download.
final lowPower = ValueNotifier<bool>(false);

/// The page behind every main tab: plain white, as in the template.
class SkyBackground extends StatelessWidget {
  final Widget child;
  const SkyBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ColoredBox(color: K.surface, child: child);
}

/// A white box with a hairline edge that groups a block, like the
/// template's post card.
class KPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const KPanel({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: K.rPanel,
      border: Border.all(color: K.outlineVariant),
    ),
    child: child,
  );
}

/// White card: radius 16 and a hairline edge, no shadow (one or the other,
/// never both). With a [color], a flat tinted card with neither.
/// [borderColor] marks one card out, such as an unverified bulletin.
class KCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  const KCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.color, this.borderColor, this.onTap});

  /// On the white page: a plain card has a hairline edge and no shadow, a
  /// tinted card has neither, and [borderColor] replaces the hairline.
  @override
  Widget build(BuildContext context) {
    final edge = borderColor;
    final side = edge != null
        ? BorderSide(color: edge, width: 1.5)
        : color == null
        ? const BorderSide(color: K.outlineVariant)
        : BorderSide.none;
    return Material(
      color: color ?? Colors.white,
      shape: RoundedRectangleBorder(borderRadius: K.rCard, side: side),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// A titled block, as in the template's "People" and "Conversations": a
/// regular-weight heading, optional "i" and right-hand action.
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
                Expanded(
                  child: Row(
                    children: [
                      Flexible(child: Text(title, style: tt.headlineSmall)),
                      if (info != null) InfoButton(title: title, message: info!),
                    ],
                  ),
                ),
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

/// A list heading in regular weight, with an optional right-hand action.
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(top: 24, bottom: 8, start: 4),
    child: Row(
      children: [
        Expanded(child: Text(text, style: Theme.of(context).textTheme.headlineSmall)),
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
                  if (badge != null) ...[const SizedBox(width: 8), Pill(badge!, color: K.accent, filled: true)],
                  const Spacer(),
                  if (note != null) Text(note!, style: metaStyle()),
                ],
              ),
            ),
          for (final (i, c) in children.indexed) ...[if (i > 0) const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: K.surfaceHigh), c],
        ],
      ),
    );
  }
}

/// Small grey text for times, distances and units.
TextStyle metaStyle({Color color = K.outline, double size = 12.5}) =>
    TextStyle(fontFamily: K.font, fontSize: size, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.35, color: color);

/// "350 m · 12 min ago" style text.
class MetaLine extends StatelessWidget {
  final List<String> parts;
  final Color color;
  const MetaLine(this.parts, {super.key, this.color = K.outline});
  @override
  Widget build(BuildContext context) => Text(
    // Non-breaking spaces inside each part, so a line wraps only between parts.
    parts.where((p) => p.isNotEmpty).map((p) => p.replaceAll(' ', '\u00A0')).join(' · '),
    style: metaStyle(color: color),
  );
}

/// A big bold number with its unit in grey ("12/40").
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
          style: TextStyle(fontSize: size, height: 1.1, fontWeight: FontWeight.w500, letterSpacing: -0.8, color: color),
        ),
        if (unit != null)
          TextSpan(
            text: unit,
            style: TextStyle(fontSize: size * 0.55, fontWeight: FontWeight.w500, color: K.outline),
          ),
      ],
    ),
  );
}

/// The share 0..1 as a whole percent, rounded down so a centre that is still
/// short never shows "100%". The tiny nudge keeps 0.29 at 29, not 28.
int coverPercent(double share) => (share.clamp(0.0, 1.0) * 100 + 1e-9).floor();

/// A ring filled to [share], with the percent in the middle and an optional
/// word under it. It sweeps clockwise from the top, or the other way in RTL.
/// With [segments], the filled part is split into soft colour arcs, one per
/// part, as in the template; their shares add up to [share].
class CoverRing extends StatelessWidget {
  final double share;
  final double size;
  final Color color;
  final String? label;
  final List<(double, Color)>? segments;

  /// A small icon above the percent, for the big ring.
  final IconData? icon;
  const CoverRing({super.key, required this.share, required this.size, required this.color, this.label, this.icon, this.segments});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final big = size >= 90;
    final pct = '${coverPercent(share)}%';
    final parts = segments ?? [(share, color)];
    return Semantics(
      label: label == null ? pct : '$pct $label',
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _RingPainter(
              [for (final (v, c) in parts) (v.clamp(0.0, 1.0), c)],
              size * (big ? 0.1 : 0.12),
              Directionality.of(context) == TextDirection.rtl,
              inner: big,
            ),
            child: Padding(
              padding: EdgeInsets.all(size * 0.22),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[Icon(icon, size: 28, color: K.outline), const SizedBox(height: 4)],
                    Text(
                      pct,
                      style: big
                          ? tt.displaySmall?.copyWith(fontSize: 48, fontWeight: FontWeight.w500, letterSpacing: -2)
                          : tt.titleSmall?.copyWith(fontWeight: FontWeight.w500),
                    ),
                    if (label != null) Text(label!, style: tt.bodySmall?.copyWith(color: K.outline)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final List<(double, Color)> parts;
  final double stroke;
  final bool rtl;

  /// A thin circle inside the ring, as in the template's big ring.
  final bool inner;
  _RingPainter(this.parts, this.stroke, this.rtl, {this.inner = false});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, pen..color = K.surfaceMid);
    if (inner) {
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = K.outlineVariant;
      canvas.drawCircle(size.center(Offset.zero), size.width / 2 - stroke * 1.9, line);
    }
    // Later arcs are drawn first, so each round cap sits over the next arc.
    final dir = rtl ? -1.0 : 1.0;
    final starts = <double>[];
    var at = -math.pi / 2;
    for (final (v, _) in parts) {
      starts.add(at);
      at += dir * 2 * math.pi * v;
    }
    for (var i = parts.length - 1; i >= 0; i--) {
      final (v, c) = parts[i];
      if (v <= 0) continue;
      canvas.drawArc(rect, starts[i], dir * 2 * math.pi * v, false, pen..color = c);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.stroke != stroke || old.rtl != rtl || old.inner != inner || old.parts.toString() != parts.toString();
}

/// A settings line in its own outlined box: icon, label, and a control or an
/// arrow in a small circle on the far end.
class OutlineRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  const OutlineRow({super.key, required this.icon, required this.label, this.trailing, this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: K.rRow,
      side: BorderSide(color: K.outlineVariant),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 14, 6),
          child: Row(
            children: [
              Icon(icon, size: 22, color: K.onSurface),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge)),
              trailing ?? const CircleChevron(),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The template's small arrow in a thin circle, at the end of a row or a
/// "View all" link.
class CircleChevron extends StatelessWidget {
  final double size;
  const CircleChevron({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: K.outline, width: 1.2),
    ),
    // The icon turns round by itself in Arabic.
    child: Icon(Icons.chevron_right_rounded, size: size * 0.75, color: K.outline),
  );
}

/// One real count, as in the template's profile: a coloured icon, the
/// number, and a small grey label. Tapping it can jump to what it counts.
class StatChip extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  const StatChip({super.key, required this.icon, required this.value, required this.label, this.color = K.accent, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 24, color: color),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: tt.titleMedium?.copyWith(fontSize: 17)),
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: tt.bodySmall?.copyWith(fontSize: 12, color: K.outline),
          ),
        ],
      ),
    );
    return Semantics(
      button: onTap != null,
      label: '$value $label',
      child: ExcludeSemantics(
        child: onTap == null ? body : InkWell(borderRadius: K.r12, onTap: onTap, child: body),
      ),
    );
  }
}

/// A big number on a soft colour with a label under it. Tapping it can jump
/// to the list it counts.
class PastelTile extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  final IconData? icon;
  final VoidCallback? onTap;
  const PastelTile({super.key, required this.value, required this.label, required this.color, this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: onTap != null,
      label: '$value $label',
      child: ExcludeSemantics(
        child: Material(
          color: color,
          borderRadius: K.rCard,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (icon != null) ...[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(color: Color(0x80FFFFFF), shape: BoxShape.circle),
                      child: Icon(icon, size: 18, color: K.onSurface),
                    ),
                    const SizedBox(height: 18),
                  ],
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      value,
                      style: tt.displaySmall?.copyWith(fontSize: 40, fontWeight: FontWeight.w400, letterSpacing: -1.6, color: K.onSurface),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall?.copyWith(color: K.onSurface),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Equal tabs side by side, as in the template: the chosen one filled
/// Rescue Red with white words, the others white with a hairline. A tab can
/// show a count in brackets.
class ViewSwitch<T> extends StatelessWidget {
  /// Value, label and an optional count shown after the label.
  final List<(T, String, int?)> items;
  final T value;
  final ValueChanged<T> onChanged;
  const ViewSwitch({super.key, required this.items, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    return Row(
      children: [
        for (final (i, (v, label, count)) in items.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              container: true,
              button: true,
              selected: v == value,
              label: count == null ? label : '$label $count',
              onTap: () => onChanged(v),
              child: ExcludeSemantics(
                child: AnimatedContainer(
                  duration: K.fast,
                  curve: K.curve,
                  decoration: BoxDecoration(
                    color: v == value ? K.accent : Colors.white,
                    borderRadius: K.r12,
                    border: Border.all(color: v == value ? K.accent : K.outlineVariant),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: K.r12,
                      onTap: () => onChanged(v),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 46),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                count == null ? label : '$label ($count)',
                                maxLines: 1,
                                style: style?.copyWith(color: v == value ? Colors.white : K.onSurface),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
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

/// Small rounded label.
class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  final IconData? icon;

  /// White behind the words, for use on a pastel row.
  final bool white;
  const Pill(this.text, {super.key, required this.color, this.filled = false, this.icon, this.white = false});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: filled ? color : (white ? Colors.white : color.withValues(alpha: 0.11)), borderRadius: K.r8),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 14, color: filled ? Colors.white : ink(color)), const SizedBox(width: 4)],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: K.font, fontSize: 12.5, fontWeight: FontWeight.w400, height: 16 / 12.5, color: filled ? Colors.white : ink(color)),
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
  final bool white;
  const StatusChip({super.key, required this.label, required this.icon, required this.color, this.white = false});
  @override
  Widget build(BuildContext context) => Pill(label, color: color, icon: icon, white: white);
}

/// An icon in a soft circle of its colour.
class TintIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const TintIcon(this.icon, {super.key, this.color = K.inverseSurface, this.size = 44});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color.withValues(alpha: 0.11), shape: BoxShape.circle),
    child: Icon(icon, color: color, size: size * 0.5),
  );
}

/// White circle with a soft shadow, for secondary actions (the sample's
/// close and share buttons).
class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final double size;

  /// Over the map: a soft shadow and no edge. On a page: a hairline, no shadow.
  final bool floating;
  const RoundIconButton({super.key, required this.icon, required this.label, this.onTap, this.color = K.onSurface, this.size = 52, this.floating = false});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: floating ? K.shadow : null),
      child: Material(
        color: Colors.white,
        shape: CircleBorder(side: floating ? BorderSide.none : const BorderSide(color: K.outlineVariant)),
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
  // Scrolls, so a long message never overflows a small screen.
  isScrollControlled: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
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

/// A big bold question headline.
class Headline extends StatelessWidget {
  final String text;
  const Headline(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(top: 14, bottom: 16, start: 2),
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

/// The Sanad mark: a Rescue Red circle.
class SanadMark extends StatelessWidget {
  final double size;
  const SanadMark({super.key, this.size = 32});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(color: K.accent, shape: BoxShape.circle),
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
        const SanadMark(size: 30),
        const SizedBox(width: 9),
        Text('Sanad', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w500, letterSpacing: -0.4)),
        const Spacer(),
        ...actions,
      ],
    ),
  );
}

/// "Online" / "Offline" / "Offline · 12 to share".
class ConnectionPill extends StatelessWidget {
  final bool? online;
  final int toShare;

  /// Solid white with a soft shadow, for use over the map.
  final bool floating;

  /// Over the map: a round wifi button with no words when there is nothing
  /// to share, so the crisis name keeps its room.
  final bool compact;
  const ConnectionPill({super.key, required this.online, this.toShare = 0, this.floating = false, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final on = online ?? false;
    final text = [
      online == null ? t('Checking') : (on ? t('Online') : t('Offline')),
      if (toShare > 0) t('{n} to share', {'n': toShare}),
    ].join(' · ');
    // The same wifi icon everywhere, with the word beside it (no status dot).
    final wifi = online == false ? Icons.wifi_off_rounded : Icons.wifi_rounded;
    final iconColor = online == null ? K.outline : ink(on ? K.green : K.orange);
    if (floating && compact && toShare == 0) {
      return Semantics(
        label: text,
        child: Container(
          width: 50,
          height: 50,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: K.shadow),
          child: Icon(wifi, size: 22, color: iconColor),
        ),
      );
    }
    if (floating) {
      return Semantics(
        label: text,
        child: Container(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99), boxShadow: K.shadow),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(wifi, size: 15, color: iconColor),
              const SizedBox(width: 6),
              Text(text, style: metaStyle(color: K.onSurfaceVariant, size: 12)),
            ],
          ),
        ),
      );
    }
    return Semantics(
      label: text,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: K.surfaceMid, borderRadius: BorderRadius.circular(99)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(wifi, size: 15, color: iconColor),
            const SizedBox(width: 6),
            Text(text, style: metaStyle(color: K.onSurfaceVariant, size: 12)),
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

  /// Over the map: a soft shadow and no edge. On a page: a hairline, no shadow.
  final bool floating;
  const EventChip({super.key, required this.event, required this.onTap, required this.now, this.floating = false});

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
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: const BorderRadius.all(Radius.circular(99)), boxShadow: floating ? K.shadow : null),
        child: Material(
          color: Colors.white,
          shape: StadiumBorder(side: floating ? BorderSide.none : const BorderSide(color: K.outlineVariant)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 14, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(color: K.accentSoft, shape: BoxShape.circle),
                    child: Icon(e?.type.icon ?? Icons.add_rounded, size: 20, color: K.accentInk),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          text,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w500),
                        ),
                        if (sub != null) Text(sub, style: metaStyle(size: 12)),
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
      ),
    );
  }
}

/// A button label: the icon and the words, as plain as the template's
/// buttons. The icon takes the button's own colour; [color] is kept for
/// callers and no longer used.
class ButtonLabel extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const ButtonLabel(this.icon, this.text, {super.key, this.color = K.accentInk});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 20),
      const SizedBox(width: 10),
      Flexible(child: Text(text, overflow: TextOverflow.ellipsis)),
    ],
  );
}

void toast(BuildContext context, String text) => toastOn(ScaffoldMessenger.of(context), text);

/// For use after the screen that asked has closed: get the messenger first.
void toastOn(ScaffoldMessengerState m, String text) {
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 3)));
}

/// A toast with "Undo", for a one-tap action that is easy to hit by mistake.
/// It leaves after 6 seconds; a toast with an action would otherwise stay.
void toastUndo(ScaffoldMessengerState m, String text, VoidCallback undo) {
  m.hideCurrentSnackBar();
  m.showSnackBar(
    SnackBar(
      content: Text(text),
      duration: const Duration(seconds: 6),
      persist: false,
      action: SnackBarAction(label: t('Undo'), onPressed: undo),
    ),
  );
}
