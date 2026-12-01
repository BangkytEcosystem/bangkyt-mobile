import 'package:bangkyt/core/themes/base_colors.dart';
import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('renders its label and fires onPressed', (tester) async {
    var taps = 0;
    await tester.pumpApp(MainButton(label: 'Mulai', onPressed: () => taps++));

    expect(find.text('Mulai'), findsOneWidget);
    await tester.tap(find.byType(MainButton));
    expect(taps, 1);
  });

  testWidgets('is at least 56 dp tall in every style', (tester) async {
    for (final style in ButtonStyleType.values) {
      await tester.pumpApp(
        MainButton(label: 'Mulai', onPressed: () {}, styleType: style),
      );
      expect(
        tester.getSize(find.byType(MainButton)).height,
        greaterThanOrEqualTo(56),
      );
    }
  });

  testWidgets('loading state ignores taps and hides the label', (tester) async {
    var taps = 0;
    await tester.pumpApp(
      MainButton(label: 'Mulai', onPressed: () => taps++, isLoading: true),
    );

    expect(find.text('Mulai'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(MainButton));
    expect(taps, 0);
  });

  testWidgets('disabled filled buttons look the same for every variant', (
    tester,
  ) async {
    for (final variant in ButtonVariant.values) {
      await tester.pumpApp(
        MainButton(label: 'Mulai', onPressed: null, variant: variant),
      );

      final style = tester
          .widget<FilledButton>(find.byType(FilledButton))
          .style!;
      const disabled = {WidgetState.disabled};
      expect(
        style.foregroundColor!.resolve(disabled),
        BaseColors.textDisabled,
        reason: '$variant foreground',
      );
      expect(
        style.backgroundColor!.resolve(disabled),
        BaseColors.border,
        reason: '$variant background',
      );
    }
  });

  testWidgets('disabled when onPressed is null', (tester) async {
    await tester.pumpApp(const MainButton(label: 'Mulai', onPressed: null));

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });
}
