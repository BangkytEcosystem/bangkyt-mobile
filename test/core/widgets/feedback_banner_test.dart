import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('shows the message with an icon for every tone', (tester) async {
    for (final tone in FeedbackTone.values) {
      await tester.pumpApp(
        FeedbackBanner(message: 'Turunkan bahu, rileks.', tone: tone),
      );

      expect(find.text('Turunkan bahu, rileks.'), findsOneWidget);
      expect(find.byType(Icon), findsOneWidget);
    }
  });

  testWidgets('is at least 56 dp tall', (tester) async {
    await tester.pumpApp(const FeedbackBanner(message: 'Bagus!'));

    expect(
      tester.getSize(find.byType(FeedbackBanner)).height,
      greaterThanOrEqualTo(56),
    );
  });

  group('overlay variant', () {
    testWidgets('is smaller than the standard banner', (tester) async {
      await tester.pumpApp(
        const Column(
          children: [
            FeedbackBanner(message: 'Bagus! Pertahankan.'),
            FeedbackBanner.overlay(message: 'Bagus! Pertahankan.'),
          ],
        ),
      );

      final standard = tester.getSize(find.byType(FeedbackBanner).first);
      final overlay = tester.getSize(find.byType(FeedbackBanner).last);

      expect(overlay.height, lessThan(standard.height));
      expect(overlay.height, greaterThanOrEqualTo(40));
    });

    testWidgets('keeps the message at a readable size', (tester) async {
      await tester.pumpApp(
        const FeedbackBanner.overlay(message: 'Bagus! Pertahankan.'),
      );

      final text = tester.widget<Text>(find.text('Bagus! Pertahankan.'));

      expect(text.style!.fontSize, greaterThanOrEqualTo(18));
    });

    testWidgets('lets the camera show through the background only', (
      tester,
    ) async {
      await tester.pumpApp(
        const FeedbackBanner.overlay(message: 'Bagus! Pertahankan.'),
      );

      final box = tester.widget<Container>(
        find.descendant(
          of: find.byType(FeedbackBanner),
          matching: find.byType(Container),
        ),
      );
      final background = (box.decoration! as BoxDecoration).color!;
      final text = tester.widget<Text>(find.text('Bagus! Pertahankan.'));

      expect(background.a, FeedbackBanner.overlayOpacity);
      expect(background.a, lessThan(1));
      expect(text.style!.color!.a, 1);
    });

    testWidgets('stays readable over a black camera view for every tone', (
      tester,
    ) async {
      // Worst case: the backdrop is pure black, which darkens the tinted
      // background the most. WCAG asks 3:1 for large or bold text.
      for (final tone in FeedbackTone.values) {
        await tester.pumpApp(
          ColoredBox(
            color: Colors.black,
            child: FeedbackBanner.overlay(message: 'Tes', tone: tone),
          ),
        );

        final box = tester.widget<Container>(
          find.descendant(
            of: find.byType(FeedbackBanner),
            matching: find.byType(Container),
          ),
        );
        final tint = (box.decoration! as BoxDecoration).color!;
        final onBlack = Color.alphaBlend(tint, Colors.black);
        final foreground = tester.widget<Text>(find.text('Tes')).style!.color!;

        final a = onBlack.computeLuminance();
        final b = foreground.computeLuminance();
        final ratio =
            (a > b ? a + 0.05 : b + 0.05) / (a > b ? b + 0.05 : a + 0.05);

        expect(ratio, greaterThanOrEqualTo(3), reason: tone.name);
      }
    });
  });
}
