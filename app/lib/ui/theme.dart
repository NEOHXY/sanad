import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/models.dart';
import '../domain/rules.dart';

/// Design tokens. The look follows the video template (2026-12-19): white
/// pages, light iOS-style type (Inter stands in for SF Pro, which may only
/// ship on Apple platforms), hairline-edged white boxes with 14-16 px
/// corners, pastel inbox rows, a ring split into soft colour arcs, and
/// Rescue Red for emphasis (the main button, the chosen tab, links).
class K {
  static const surface = Colors.white;
  static const surfaceLow = Color(0xFFF7F7F8);

  /// The template's grey buttons and search fields.
  static const surfaceMid = Color(0xFFF2F2F4);
  static const surfaceHigh = Color(0xFFE9E9EC);
  static const surfaceHighest = Color(0xFFDCDCE0);
  static const onSurface = Color(0xFF141416);

  /// Second-line text, also on the pastel rows (5.9:1 or more on each).
  static const onSurfaceVariant = Color(0xFF55585F);
  static const secondary = Color(0xFF6A6E79);

  /// Hints and grey meta text on white: 5.2:1.
  static const outline = Color(0xFF696D7A);

  /// Hairline edges.
  static const outlineVariant = Color(0xFFE6E6EA);

  /// Dark chips and dark buttons.
  static const inverseSurface = Color(0xFF17181D);

  /// Rescue Red, the emphasis: filled buttons, the chosen tab and switch,
  /// links, the logo. White text on it is 5.1:1, so labels of any size pass.
  static const accent = Color(0xFFC9382F);

  /// Red for text and small icons on white (6.5:1).
  static const accentInk = Color(0xFFB3261E);
  static const accentSoft = Color(0xFFFDECEA);

  /// "Claimed / on the way".
  static const blue = Color(0xFF1D56C4);

  static const night = Color(0xFF101114);
  static const nightCard = Color(0xFF1C1D22);
  static const nightLine = Color(0xFF2E3037);

  // Status colours only.
  static const red = Color(0xFFDC2626);
  static const orange = Color(0xFFEA580C);
  static const amber = Color(0xFFD97706);
  static const green = Color(0xFF15803D);

  static const error = Color(0xFFBA1A1A);
  static const errorContainer = Color(0xFFFFDAD6);

  static const font = 'Inter';

  static const r8 = BorderRadius.all(Radius.circular(8));
  static const r12 = BorderRadius.all(Radius.circular(12));
  static const r16 = BorderRadius.all(Radius.circular(14));
  static const rCard = BorderRadius.all(Radius.circular(16));

  /// Boxes that group a block on the page.
  static const rPanel = BorderRadius.all(Radius.circular(16));

  /// Outlined settings rows.
  static const rRow = BorderRadius.all(Radius.circular(14));

  /// Pastel inbox rows, as in the template (dark text passes 11:1 on each).
  static const tintGreen = Color(0xFFE6F3DF);
  static const tintYellow = Color(0xFFFBF1D5);
  static const tintPeach = Color(0xFFFCE7DA);
  static const tintRose = Color(0xFFFBE2DE);
  static const tintBlue = Color(0xFFE2ECFA);
  static const tintLilac = Color(0xFFE9E4FA);
  static const tints = [tintGreen, tintYellow, tintPeach, tintRose, tintBlue, tintLilac];

  /// Number tiles (dark text on both passes 11:1).
  static const pastelAmber = Color(0xFFF7DE8A);
  static const pastelLilac = Color(0xFFDCD3FB);

  /// The soft arcs of the ring and the bars under it.
  static const barGreen = Color(0xFFBDE5A2);
  static const barYellow = Color(0xFFF6D88A);
  static const barRed = Color(0xFFF09B8B);
  static const barBlue = Color(0xFFAFCBF3);

  static const shadow = [
    BoxShadow(color: Color(0x12141416), blurRadius: 24, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x08141416), blurRadius: 3, offset: Offset(0, 1)),
  ];

  static const fast = Duration(milliseconds: 220);
  static const medium = Duration(milliseconds: 380);
  static const curve = Curves.easeOutCubic;
}

// ---------------------------------------------------------------- status

/// [c] darkened for words and small icons on white or on a pale tint of [c],
/// so coloured text passes 4.5:1 (checked for every status colour).
Color ink(Color c) => Color.lerp(c, Colors.black, 0.25)!;

Color urgencyColor(Urgency u) => switch (u) {
  Urgency.critical => K.red,
  Urgency.urgent => K.orange,
  Urgency.normal => K.amber,
};

IconData urgencyIcon(Urgency u) => switch (u) {
  Urgency.critical => Icons.sos_rounded,
  Urgency.urgent => Icons.priority_high_rounded,
  Urgency.normal => Icons.schedule_rounded,
};

String urgencyLabel(Urgency u) => switch (u) {
  Urgency.critical => 'Critical',
  Urgency.urgent => 'Urgent',
  Urgency.normal => 'Normal',
};

/// The colour of a need on the board: its urgency while open, blue while
/// someone is on it, green when done, grey when cancelled.
Color needColor(Need n, DateTime now) => switch (n.status) {
  NeedStatus.open => urgencyColor(urgencyOf(urgencyScore(n, now))),
  NeedStatus.claimed || NeedStatus.onTheWay => K.blue,
  NeedStatus.done => K.green,
  NeedStatus.cancelled => K.outline,
};

/// The pastel row behind a need in a list, like the template's inbox.
Color needTint(Need n, DateTime now) => switch (n.status) {
  NeedStatus.open => switch (urgencyOf(urgencyScore(n, now))) {
    Urgency.critical => K.tintRose,
    Urgency.urgent => K.tintPeach,
    Urgency.normal => K.tintYellow,
  },
  NeedStatus.claimed || NeedStatus.onTheWay => K.tintBlue,
  NeedStatus.done => K.tintGreen,
  NeedStatus.cancelled => K.surfaceMid,
};

IconData needStatusIcon(Need n, DateTime now) => switch (n.status) {
  NeedStatus.open => urgencyIcon(urgencyOf(urgencyScore(n, now))),
  NeedStatus.claimed || NeedStatus.onTheWay => Icons.directions_run_rounded,
  NeedStatus.done => Icons.check_circle_rounded,
  NeedStatus.cancelled => Icons.history_rounded,
};

String needStatusLabel(Need n, DateTime now) => n.status == NeedStatus.open ? urgencyLabel(urgencyOf(urgencyScore(n, now))) : n.status.label;

Color statusColor(NeedStatus s) => switch (s) {
  NeedStatus.open => K.amber,
  NeedStatus.claimed || NeedStatus.onTheWay => K.blue,
  NeedStatus.done => K.green,
  NeedStatus.cancelled => K.outline,
};

// ---------------------------------------------------------------- theme

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: K.accent,
    onPrimary: Colors.white,
    primaryContainer: K.accentSoft,
    onPrimaryContainer: K.accentInk,
    secondary: K.secondary,
    onSecondary: Colors.white,
    secondaryContainer: K.surfaceMid,
    onSecondaryContainer: K.onSurface,
    error: K.error,
    onError: Colors.white,
    errorContainer: K.errorContainer,
    onErrorContainer: Color(0xFF93000A),
    surface: K.surface,
    onSurface: K.onSurface,
    onSurfaceVariant: K.onSurfaceVariant,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: K.surfaceLow,
    surfaceContainer: K.surfaceMid,
    surfaceContainerHigh: K.surfaceHigh,
    surfaceContainerHighest: K.surfaceHighest,
    outline: K.outline,
    outlineVariant: K.outlineVariant,
    inverseSurface: K.inverseSurface,
    onInverseSurface: Color(0xFFF2F2F5),
    surfaceTint: Colors.transparent,
  );
  final base = ThemeData(useMaterial3: true, fontFamily: K.font, colorScheme: scheme);
  final t = base.textTheme;
  // Light, as in the template: titles regular, names and numbers medium,
  // nothing bold. Large sizes are tracked in, as SF Pro Display is.
  return base.copyWith(
    scaffoldBackgroundColor: K.surface,
    textTheme: t.copyWith(
      displaySmall: t.displaySmall?.copyWith(fontSize: 34, height: 40 / 34, fontWeight: FontWeight.w500, letterSpacing: -1.0),
      headlineMedium: t.headlineMedium?.copyWith(fontSize: 28, height: 34 / 28, fontWeight: FontWeight.w400, letterSpacing: -0.7),
      headlineSmall: t.headlineSmall?.copyWith(fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w400, letterSpacing: -0.45),
      titleLarge: t.titleLarge?.copyWith(fontSize: 20, height: 25 / 20, fontWeight: FontWeight.w500, letterSpacing: -0.35),
      titleMedium: t.titleMedium?.copyWith(fontSize: 16, height: 21 / 16, fontWeight: FontWeight.w500, letterSpacing: -0.2),
      titleSmall: t.titleSmall?.copyWith(fontSize: 14.5, height: 19 / 14.5, fontWeight: FontWeight.w500, letterSpacing: -0.1),
      bodyLarge: t.bodyLarge?.copyWith(fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w400, letterSpacing: -0.15),
      bodyMedium: t.bodyMedium?.copyWith(fontSize: 14.5, height: 20 / 14.5, fontWeight: FontWeight.w400, letterSpacing: -0.1),
      bodySmall: t.bodySmall?.copyWith(fontSize: 13, height: 17 / 13, fontWeight: FontWeight.w400, color: K.onSurfaceVariant),
      labelLarge: t.labelLarge?.copyWith(fontSize: 14.5, fontWeight: FontWeight.w500, letterSpacing: -0.1),
      labelMedium: t.labelMedium?.copyWith(fontSize: 12.5, height: 16 / 12.5, fontWeight: FontWeight.w500),
      labelSmall: t.labelSmall?.copyWith(fontSize: 11.5, height: 14 / 11.5, fontWeight: FontWeight.w500, letterSpacing: 0),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()}),
    // The template's title bar: a round outlined back button and the title
    // centred, in regular weight.
    appBarTheme: const AppBarTheme(
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      toolbarHeight: 64,
      leadingWidth: 68,
      titleTextStyle: TextStyle(fontFamily: K.font, fontSize: 20, fontWeight: FontWeight.w400, letterSpacing: -0.4, color: K.onSurface),
    ),
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (context) => const RoundGlyph(Icons.arrow_back_ios_new_rounded, size: 18),
      closeButtonIconBuilder: (context) => const RoundGlyph(Icons.close_rounded),
    ),
    cardTheme: const CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: K.rCard,
        side: BorderSide(color: K.outlineVariant),
      ),
      margin: EdgeInsets.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: K.accent,
        foregroundColor: Colors.white,
        disabledBackgroundColor: K.surfaceHigh,
        disabledForegroundColor: K.outline,
        minimumSize: const Size(0, 54),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        iconSize: 20,
        textStyle: const TextStyle(fontFamily: K.font, fontSize: 16, fontWeight: FontWeight.w500, letterSpacing: -0.15),
        shape: const RoundedRectangleBorder(borderRadius: K.r12),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        // The template's white button with a hairline.
        minimumSize: const Size(0, 50),
        backgroundColor: Colors.white,
        foregroundColor: K.onSurface,
        iconColor: K.onSurface,
        side: const BorderSide(color: K.outlineVariant),
        textStyle: const TextStyle(fontFamily: K.font, fontSize: 15, fontWeight: FontWeight.w500),
        shape: const RoundedRectangleBorder(borderRadius: K.r12),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: K.accentInk,
        textStyle: const TextStyle(fontFamily: K.font, fontSize: 15, fontWeight: FontWeight.w500),
        shape: const RoundedRectangleBorder(borderRadius: K.r12),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      // The template's small grey tags; the chosen one is filled Rescue Red,
      // like its chosen tab (white on it: 5.1:1).
      shape: const RoundedRectangleBorder(borderRadius: K.r8),
      side: BorderSide.none,
      backgroundColor: K.surfaceMid,
      selectedColor: K.accent,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        fontFamily: K.font,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : K.onSurface),
      ),
      secondaryLabelStyle: const TextStyle(fontFamily: K.font, fontSize: 14, fontWeight: FontWeight.w400, color: Colors.white),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: K.r16, borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: K.r16, borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: K.r16,
        borderSide: BorderSide(color: K.accent, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: K.r16,
        borderSide: BorderSide(color: K.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: K.r16,
        borderSide: BorderSide(color: K.error, width: 1.4),
      ),
      filled: true,
      fillColor: K.surfaceMid,
      hintStyle: TextStyle(color: K.outline, fontWeight: FontWeight.w400),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: K.surfaceHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20))),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: K.inverseSurface,
      // Light red on the dark toast: 9.6:1.
      actionTextColor: Color(0xFFFFB4AB),
      contentTextStyle: TextStyle(fontFamily: K.font, fontSize: 14.5, fontWeight: FontWeight.w400, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: K.r12),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: K.accent, linearTrackColor: K.surfaceMid),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? K.accent : K.surfaceHighest),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: const SliderThemeData(activeTrackColor: K.accent, thumbColor: K.accent, inactiveTrackColor: K.surfaceHigh),
    dividerTheme: const DividerThemeData(color: K.outlineVariant, space: 1),
  );
}

/// An icon in a 44 px circle with a hairline edge: the template's back and
/// close buttons.
class RoundGlyph extends StatelessWidget {
  final IconData icon;
  final double size;
  const RoundGlyph(this.icon, {super.key, this.size = 20});

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      border: Border.all(color: K.outlineVariant),
    ),
    child: Icon(icon, size: size, color: K.onSurface),
  );
}
