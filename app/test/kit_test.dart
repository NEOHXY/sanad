import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/domain/models.dart';
import 'package:sanad/features/help/cards.dart';
import 'package:sanad/ui/kit.dart';
import 'package:sanad/ui/theme.dart';

Widget host(Widget child, {double scale = 1}) => MaterialApp(
  theme: buildTheme(),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

final now = DateTime(2026, 12, 18, 12);

Need need(String id, {String note = ''}) => Need(
  id: id,
  eventId: 'e1',
  category: NeedCategory.food,
  people: 1,
  flags: const {},
  lat: 2.24,
  lng: 102.27,
  note: note,
  phone: null,
  status: NeedStatus.open,
  createdById: 'p',
  createdByName: 'P',
  claimedById: null,
  claimedByName: null,
  createdAt: now,
  updatedAt: now,
  version: 1,
  history: const [],
);

Widget mini(Need n) => MiniNeedCard(need: n, distance: '2.4 km', now: now, onTap: () {});

void main() {
  test('cover percent rounds down and stays within 0 to 100', () {
    expect(coverPercent(0.625), 62);
    expect(coverPercent(0.996), 99);
    expect(coverPercent(1.4), 100);
    expect(coverPercent(-0.1), 0);
    expect(coverPercent(0.29), 29, reason: '0.29 * 100 is 28.999... in floating point');
  });

  testWidgets('the ring shows the percent and its label', (tester) async {
    await tester.pumpWidget(host(const CoverRing(share: 0.5, size: 120, color: K.green, label: 'covered')));
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('covered'), findsOneWidget);
  });

  testWidgets('the view switch reports taps and marks the chosen one', (tester) async {
    int? picked;
    await tester.pumpWidget(
      host(ViewSwitch<int>(items: const [(0, 'Short', 3), (1, 'Centres', 4), (2, 'Pledges', 0)], value: 0, onChanged: (v) => picked = v)),
    );
    await tester.tap(find.textContaining('Centres'));
    expect(picked, 1);
    expect(tester.getSemantics(find.textContaining('Short')), isSemantics(isSelected: true, isButton: true));
    expect(tester.getSemantics(find.textContaining('Pledges')), isSemantics(isSelected: false));
  });

  testWidgets('an outline row with no trailing shows an arrow and is tall enough', (tester) async {
    await tester.pumpWidget(host(OutlineRow(icon: Icons.info_outline_rounded, label: 'Limits', onTap: () {})));
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    expect(tester.getSize(find.byType(OutlineRow)).height, greaterThanOrEqualTo(56));
  });

  testWidgets('stat chips and tiles do not overflow with large text', (tester) async {
    await tester.pumpWidget(
      host(
        const SizedBox(
          width: 96,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatChip(icon: Icons.history_rounded, value: '12345', label: 'Changes logged here'),
              PastelTile(value: '2307', label: 'helpers free right now', color: K.pastelLilac),
            ],
          ),
        ),
        scale: 1.3,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a mini card with no note shows its title', (tester) async {
    final n = need('a');
    await tester.pumpWidget(host(mini(n)));
    expect(find.text(needTitle(n)), findsOneWidget);
  });

  testWidgets('a mini card with a long note does not overflow with large text', (tester) async {
    await tester.pumpWidget(host(SizedBox(width: 240, child: mini(need('a', note: 'Water rising fast near the school. ' * 9))), scale: 1.3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('in Arabic the card row starts on the right', (tester) async {
    await tester.pumpWidget(
      host(
        Directionality(
          textDirection: TextDirection.rtl,
          child: NeedStrip(needs: [need('a'), need('b')], card: mini),
        ),
      ),
    );
    final first = tester.getTopLeft(find.byType(MiniNeedCard).at(0));
    final second = tester.getTopLeft(find.byType(MiniNeedCard).at(1));
    expect(first.dx, greaterThan(second.dx));
  });

  testWidgets('an empty card row builds nothing', (tester) async {
    await tester.pumpWidget(host(NeedStrip(needs: const [], card: mini)));
    expect(find.byType(SingleChildScrollView), findsNothing);
  });
}
