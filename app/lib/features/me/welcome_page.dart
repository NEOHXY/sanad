import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// First launch: pick a role, then give a name.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  Role? _role;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (_name.text.trim().isEmpty) return;
    await StoreScope.read(context).saveProfile(_name.text, _phone.text, role: _role);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return PopScope(
      canPop: _role == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _role = null);
      },
      child: Scaffold(
        body: SkyBackground(
          child: SafeArea(
            child: PageBody(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                AppHeader(actions: [const LanguageButton()]),
                const SizedBox(height: 48),
                if (_role == null) ...[
                  Text('Sanad', style: tt.displaySmall),
                  const SizedBox(height: 8),
                  Text(t('Neighbours helping neighbours in a crisis.'), style: tt.bodyLarge?.copyWith(color: K.onSurfaceVariant)),
                  const SizedBox(height: 40),
                  _RoleCard(icon: Icons.front_hand_rounded, color: K.red, title: t('I need help'), onTap: () => setState(() => _role = Role.needHelp)),
                  const SizedBox(height: 12),
                  _RoleCard(icon: Icons.volunteer_activism_rounded, color: K.accent, title: t('I can help'), onTap: () => setState(() => _role = Role.canHelp)),
                  const SizedBox(height: 16),
                  Text(t('You can change this later.'), textAlign: TextAlign.center, style: tt.bodySmall),
                ] else ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(onPressed: () => setState(() => _role = null), icon: const BackButtonIcon(), label: Text(t(_role!.label))),
                  ),
                  const SizedBox(height: 8),
                  Text(t('What should we call you?'), style: tt.headlineMedium),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _name,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(labelText: t('Your name')),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: t('Phone (optional)'),
                      helperText: t('Only shown to people you help, or who help you.'),
                      helperMaxLines: 2,
                    ),
                  ),
                  const SizedBox(height: 28),
                  FilledButton(onPressed: _name.text.trim().isEmpty ? null : _go, child: Text(t('Continue'))),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;
  const _RoleCard({required this.icon, required this.color, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) => KCard(
    onTap: onTap,
    padding: const EdgeInsets.all(20),
    child: Row(
      children: [
        TintIcon(icon, color: color, size: 56),
        const SizedBox(width: 16),
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
        const Icon(Icons.chevron_right_rounded, color: K.outline),
      ],
    ),
  );
}

/// "EN" / "MS" / "AR" button that opens the language list.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    StoreScope.of(context);
    return TextButton.icon(
      onPressed: () => showLanguageSheet(context),
      icon: const Icon(Icons.translate_rounded, size: 18),
      label: Text(lang.name.toUpperCase()),
    );
  }
}

/// The language list.
Future<void> showLanguageSheet(BuildContext context) {
  final s = StoreScope.read(context);
  return showModalBottomSheet<void>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final l in Lang.values)
            ListTile(
              title: Text(l.label),
              trailing: l == lang ? const Icon(Icons.check_rounded, color: K.accent) : null,
              onTap: () {
                s.setLang(l);
                Navigator.pop(context);
              },
            ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
}
