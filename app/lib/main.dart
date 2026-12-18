import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/store.dart';
import 'features/help/help_page.dart';
import 'features/me/me_page.dart';
import 'features/me/welcome_page.dart';
import 'features/sos/sos_page.dart';
import 'features/supplies/supplies_page.dart';
import 'features/updates/updates_page.dart';
import 'l10n/strings.dart';
import 'ui/theme.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await AppStore.load();
  runApp(SanadApp(store: store));
}

class SanadApp extends StatelessWidget {
  final AppStore store;
  const SanadApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) => StoreScope(
    store: store,
    child: Builder(
      builder: (context) {
        StoreScope.of(context); // rebuild on language change
        return MaterialApp(
          title: 'Sanad',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          locale: lang.locale,
          supportedLocales: [for (final l in Lang.values) l.locale],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const _Gate(),
        );
      },
    ),
  );
}

/// First run asks for a role and a name; after that, the main screen.
class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) => StoreScope.of(context).me == null ? const WelcomePage() : const HomeShell();
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = StoreScope.read(context);
      s.locateAtStart();
      s.watchConnection();
    });
  }

  // The tabs have no app bar, so they state their dark status bar icons
  // here; otherwise SOS's white icons stay on after it closes.
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: Scaffold(
      extendBody: true,
      body: SkyBackground(
        child: IndexedStack(index: _tab, children: const [HelpPage(), SuppliesPage(), UpdatesPage(), MePage()]),
      ),
      bottomNavigationBar: PillNav(
        index: _tab,
        dots: {if (_tab != 2 && StoreScope.of(context).newUpdates > 0) 2},
        onTap: (i) {
          setState(() => _tab = i);
          if (i == 2) StoreScope.read(context).markUpdatesSeen();
        },
        onSos: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SosPage())),
      ),
    ),
  );
}

/// The bottom bar, as in the template: a flat white bar with a hairline on
/// top, four outline icons with small words (the chosen one dark and
/// filled), and a round red SOS button at the end.
class PillNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onSos;
  final Set<int> dots;
  const PillNav({super.key, required this.index, required this.onTap, required this.onSos, this.dots = const {}});

  static const _items = [
    (Icons.volunteer_activism_outlined, Icons.volunteer_activism, 'Help'),
    (Icons.inventory_2_outlined, Icons.inventory_2, 'Supplies'),
    (Icons.campaign_outlined, Icons.campaign, 'Updates'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Me'),
  ];

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: K.outlineVariant)),
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 68,
        child: Row(
          children: [
            const SizedBox(width: 6),
            for (final (i, it) in _items.indexed)
              Expanded(
                child: _NavItem(
                  icon: i == index ? it.$2 : it.$1,
                  label: t(it.$3),
                  selected: i == index,
                  dot: dots.contains(i),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onTap(i);
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 4, end: 14),
              child: Semantics(
                button: true,
                label: t('SOS, emergency help'),
                child: Material(
                  color: K.red,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onSos,
                    child: const SizedBox.square(
                      dimension: 54,
                      child: Center(
                        child: ExcludeSemantics(
                          child: Text(
                            'SOS',
                            style: TextStyle(fontFamily: K.font, fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.4, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool dot;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label, required this.selected, required this.dot, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = selected ? K.onSurface : K.outline;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        borderRadius: K.r12,
        onTap: onTap,
        child: ExcludeSemantics(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, color: fg, size: 25),
                  if (dot)
                    PositionedDirectional(
                      top: -2,
                      end: -4,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF4D2E),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              // Shrinks to fit the tab when the phone's text size is large.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontFamily: K.font, fontSize: 11.5, fontWeight: selected ? FontWeight.w500 : FontWeight.w400, color: fg),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
