import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/store.dart';
import 'features/help/help_page.dart';
import 'features/me/me_page.dart';
import 'features/me/welcome_page.dart';
import 'features/sos/sos_page.dart';
import 'features/updates/updates_page.dart';
import 'l10n/strings.dart';
import 'ui/theme.dart';
import 'ui/top_bar.dart';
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
      s.locate();
      s.watchConnection();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBody: true,
    body: SkyBackground(
      child: IndexedStack(
        index: _tab,
        children: const [
          HelpPage(),
          _Soon(title: 'What\'s short?', icon: Icons.inventory_2_outlined),
          UpdatesPage(),
          MePage(),
        ],
      ),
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
  );
}

/// The floating pill bar: four tabs with labels, and a round red SOS
/// button beside it.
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

  static const _lift = [
    BoxShadow(color: Color(0x1C151A14), blurRadius: 32, spreadRadius: 1, offset: Offset(0, 12)),
    BoxShadow(color: Color(0x0D151A14), blurRadius: 6, offset: Offset(0, 2)),
  ];

  @override
  Widget build(BuildContext context) {
    final low = lowPower.value;
    final bar = Container(
      height: 70,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: low ? 1 : 0.9),
        borderRadius: const BorderRadius.all(Radius.circular(36)),
        border: Border.all(color: const Color(0xFFEDF0EB)),
      ),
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
    );
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
        child: Row(
          children: [
            Expanded(
              child: DecoratedBox(
                decoration: const BoxDecoration(borderRadius: BorderRadius.all(Radius.circular(36)), boxShadow: _lift),
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(36)),
                  child: low ? bar : BackdropFilter(filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20), child: bar),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Semantics(
              button: true,
              label: t('SOS, emergency help'),
              child: Material(
                color: K.red,
                shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 3)),
                elevation: 0,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onSos,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: _lift),
                    child: SizedBox.square(
                      dimension: 66,
                      child: Center(
                        child: ExcludeSemantics(
                          child: Text(
                            'SOS',
                            style: TextStyle(fontFamily: K.font, fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 0.5, color: Colors.white),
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
      borderRadius: BorderRadius.circular(30),
      onTap: onTap,
      child: AnimatedContainer(
        duration: K.fast,
        curve: K.curve,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(color: selected ? K.accentSoft : Colors.transparent, borderRadius: BorderRadius.circular(30)),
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
                    decoration: BoxDecoration(color: selected ? K.accent : Colors.transparent, shape: BoxShape.circle),
                    child: Icon(icon, color: selected ? Colors.white : K.secondary, size: selected ? 19 : 24),
                  ),
                  if (dot)
                    const PositionedDirectional(
                      top: -1,
                      end: -2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: K.red,
                          shape: BoxShape.circle,
                          border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 2)),
                        ),
                        child: SizedBox(width: 11, height: 11),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: TextStyle(
                  fontFamily: K.font,
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  color: selected ? K.accentInk : K.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Soon extends StatelessWidget {
  final String title;
  final IconData icon;
  const _Soon({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) => SafeArea(
    child: PageBody(
      children: [
        const TopBar(),
        Headline(t(title)),
        EmptyNote(icon: icon, title: t('Coming soon')),
      ],
    ),
  );
}
