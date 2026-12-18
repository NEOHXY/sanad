import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/features/tips/tips_page.dart';

void main() {
  test('every topic has steps and https links', () {
    for (final topic in TipTopic.values) {
      expect(tipsFor(topic), isNotEmpty, reason: '$topic');
      expect(linksFor(topic), isNotEmpty, reason: '$topic');
      for (final l in linksFor(topic)) {
        expect(Uri.parse(l.url).scheme, 'https', reason: l.url);
        expect(l.publisher, isNotEmpty);
      }
    }
  });

  test('each first aid step has a title and its own source page', () {
    final tips = tipsFor(TipTopic.firstAid);
    final links = linksFor(TipTopic.firstAid);
    expect(tips.every((t) => t.title != null), isTrue);
    expect(links.map((l) => l.label), tips.map((t) => t.title));
    expect(links.every((l) => l.url.startsWith('https://www.redcross.org.uk/first-aid/')), isTrue);
  });

  testWidgets('the page switches topic', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TipsPage()));
    expect(find.text('Move to higher ground or a higher floor.'), findsOneWidget);
    await tester.tap(find.text('First aid').first);
    await tester.pumpAndSettle();
    expect(find.text('Heavy bleeding'), findsWidgets);
    expect(find.text('Move to higher ground or a higher floor.'), findsNothing);
  });
}
