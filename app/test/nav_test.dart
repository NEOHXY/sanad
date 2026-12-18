import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/main.dart';
import 'package:sanad/ui/theme.dart';

void main() {
  testWidgets('the bottom bar switches tabs, opens SOS and has no blur', (tester) async {
    int? tapped;
    var sos = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          bottomNavigationBar: PillNav(index: 0, onTap: (i) => tapped = i, onSos: () => sos = true),
        ),
      ),
    );
    await tester.tap(find.text('Supplies'));
    expect(tapped, 1);
    await tester.tap(find.text('SOS'));
    expect(sos, isTrue);
    expect(find.byType(BackdropFilter), findsNothing);
  });
}
