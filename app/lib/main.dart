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

/// The floating glass bar from the reference: four tabs with labels on
/// smoky glass, the chosen one a white pill with a black icon circle, and a
/// round red SOS button beside it.
class PillNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onSos;
  final Set<int> dots;
  const PillNav({super.key, required this.index, required this.onTap, required this.onSos, this.dots = const {}});

  static const _items = [
    (Icons.volunteer_activism_outlined, Icons.volunteer_activism_rounded, 'Help'),
    (Icons.inventory_2_outlined, Icons.inventory_2_rounded, 'Supplies'),
    (Icons.campaign_outlined, Icons.campaign_rounded, 'Updates'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Me'),
  ];

  static const _lift = [BoxShadow(color: Color(0x26151A14), blurRadius: 28, offset: Offset(0, 10))];

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
      child: Row(
        children: [
          Expanded(
            child: Glass(
              radius: const BorderRadius.all(Radius.circular(40)),
              shadow: _lift,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: SizedBox(
                  height: 62,
                  child: Row(
                    children: [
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
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            label: t('SOS, emergency help'),
            child: DecoratedBox(
              decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: _lift),
              child: Material(
                color: K.red,
                shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 3)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onSos,
                  child: const SizedBox.square(
                    dimension: 70,
                    child: Center(
                      child: ExcludeSemantics(
                        child: Text(
                          'SOS',
                          style: TextStyle(fontFamily: K.font, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: Colors.white),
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
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: InkWell(
      borderRadius: BorderRadius.circular(34),
      onTap: onTap,
      child: AnimatedContainer(
        duration: K.fast,
        curve: K.curve,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(34),
          boxShadow: selected ? const [BoxShadow(color: Color(0x22151A14), blurRadius: 10, offset: Offset(0, 3))] : null,
        ),
        child: ExcludeSemantics(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: K.fast,
                    curve: K.curve,
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: selected ? K.onSurface : Colors.transparent, shape: BoxShape.circle),
                    child: Icon(icon, color: Colors.white, size: selected ? 18 : 24),
                  ),
                  if (dot)
                    PositionedDirectional(
                      top: -3,
                      end: -6,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF4D2E),
                          shape: BoxShape.circle,
                          border: Border.all(color: selected ? Colors.white : Colors.white70, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              // Shrinks to fit inside the tab's rounded pill when the phone's
              // text size is large.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontFamily: K.font, fontSize: 12, fontWeight: FontWeight.w700, color: selected ? K.onSurface : Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
