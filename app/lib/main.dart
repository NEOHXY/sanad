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

/// The floating frosted pill bar: four tabs as icons and a red SOS.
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

  @override
  Widget build(BuildContext context) {
    final low = lowPower.value;
    final bar = Container(
      height: 64,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: low ? Colors.white : null,
        gradient: low
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white.withValues(alpha: 0.78), Colors.white.withValues(alpha: 0.55)],
              ),
        borderRadius: const BorderRadius.all(Radius.circular(36)),
        border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 1.2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final (i, it) in _items.indexed)
            _NavItem(
              icon: i == index ? it.$2 : it.$1,
              label: t(it.$3),
              selected: i == index,
              dot: dots.contains(i),
              onTap: () {
                HapticFeedback.selectionClick();
                onTap(i);
              },
            ),
          Semantics(
            button: true,
            label: t('SOS, emergency help'),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onSos,
              child: SizedBox(
                width: 60,
                height: 48,
                child: Center(
                  child: Text(
                    'SOS',
                    style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 1, color: K.red),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(36)),
            boxShadow: [
              BoxShadow(color: Color(0x14111418), blurRadius: 40, spreadRadius: 2, offset: Offset(0, 14)),
              BoxShadow(color: Color(0x0A111418), blurRadius: 6, offset: Offset(0, 2)),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(36)),
            child: low ? bar : BackdropFilter(filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24), child: bar),
          ),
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
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: AnimatedContainer(
        duration: K.fast,
        curve: K.curve,
        width: 60,
        height: 48,
        decoration: BoxDecoration(color: selected ? K.navy : Colors.transparent, borderRadius: BorderRadius.circular(24)),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, color: selected ? Colors.white : K.secondary, size: 24),
            if (dot)
              const PositionedDirectional(
                top: 10,
                end: 16,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: K.red, shape: BoxShape.circle),
                  child: SizedBox(width: 8, height: 8),
                ),
              ),
          ],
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
