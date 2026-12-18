import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/features/help/help_page.dart';
import 'package:sanad/ui/theme.dart';

double contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (x > y ? x + 0.05 : y + 0.05) / (x > y ? y + 0.05 : x + 0.05);
}

void main() {
  test('white on the green button passes 4.5:1', () {
    expect(contrast(Colors.white, K.accent), greaterThanOrEqualTo(4.5));
    expect(contrast(K.outline, Colors.white), greaterThanOrEqualTo(4.5), reason: 'grey meta text');
  });

  test('coloured words pass 4.5:1 on white and on their pale tint', () {
    for (final c in [K.accent, K.blue, K.red, K.orange, K.amber, K.green, K.outline]) {
      final tint = Color.alphaBlend(c.withValues(alpha: 0.11), Colors.white);
      expect(contrast(ink(c), Colors.white), greaterThanOrEqualTo(4.5), reason: '$c on white');
      expect(contrast(ink(c), tint), greaterThanOrEqualTo(4.5), reason: '$c on its tint');
    }
  });

  test('a pin label slides to stay on screen; the middle stays put', () {
    expect(labelSlide(200, 400, 220), 0);
    expect(labelSlide(30, 400, 220), 88); // 118 - 30
    expect(labelSlide(390, 400, 220), -108); // 282 - 390
  });

  test('Inter is bundled in four weights', () {
    expect(K.font, 'Inter');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      expect(File('assets/fonts/Inter-$w.ttf').existsSync(), isTrue, reason: w);
    }
    expect(File('assets/fonts/Quicksand-Bold.ttf').existsSync(), isFalse);
  });

  test('type weights follow the spec', () {
    final tt = buildTheme().textTheme;
    expect(tt.bodyMedium!.fontWeight, FontWeight.w400);
    expect(tt.labelMedium!.fontWeight, FontWeight.w500);
    expect(tt.titleMedium!.fontWeight, FontWeight.w600);
    expect(tt.headlineSmall!.fontWeight, FontWeight.w700);
  });

  test('chosen chips are dark; pastel tiles keep dark text', () {
    expect(buildTheme().chipTheme.selectedColor, K.inverseSurface);
    expect(contrast(Colors.white, K.inverseSurface), greaterThanOrEqualTo(4.5));
    expect(contrast(K.onSurface, K.pastelAmber), greaterThanOrEqualTo(4.5));
    expect(contrast(K.onSurface, K.pastelGreen), greaterThanOrEqualTo(4.5));
    expect(K.rCard, const BorderRadius.all(Radius.circular(24)));
  });
}
