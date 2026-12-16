import 'package:flutter/material.dart';

import 'data/store.dart';
import 'features/help/help_page.dart';
import 'features/me/me_page.dart';
import 'features/me/welcome_page.dart';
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
    child: MaterialApp(title: 'Sanad', debugShowCheckedModeBanner: false, theme: buildTheme(), home: const _Gate()),
  );
}

/// First run asks for a name; after that, the main screen.
class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return store.me == null ? const WelcomePage() : const HomeShell();
  }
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
    // Distances read better from the phone's real place; ask once.
    WidgetsBinding.instance.addPostFrameCallback((_) => StoreScope.read(context).locate());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _tab,
      children: const [
        HelpPage(),
        _Soon(title: 'Supplies', icon: Icons.inventory_2_outlined),
        _Soon(title: 'Updates', icon: Icons.campaign_outlined),
        MePage(),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (i) => setState(() => _tab = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.volunteer_activism_outlined), selectedIcon: Icon(Icons.volunteer_activism), label: 'Help'),
        NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Supplies'),
        NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign), label: 'Updates'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Me'),
      ],
    ),
  );
}

class _Soon extends StatelessWidget {
  final String title;
  final IconData icon;
  const _Soon({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: EmptyNote(icon: icon, title: 'Coming soon'),
  );
}
