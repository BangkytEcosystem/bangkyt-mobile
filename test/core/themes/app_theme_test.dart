import 'dart:math';

import 'package:bangkyt/core/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  group('Switch', () {
    final theme = AppTheme.light.switchTheme;

    // WCAG 1.4.11: UI components need at least 3:1 against what they sit on.
    for (final selected in [false, true]) {
      test('thumb is visible against its track when selected=$selected', () {
        final states = {if (selected) WidgetState.selected};

        final contrast = _contrast(
          theme.thumbColor!.resolve(states)!,
          theme.trackColor!.resolve(states)!,
        );

        expect(contrast, greaterThanOrEqualTo(3));
      });
    }
  });
}
