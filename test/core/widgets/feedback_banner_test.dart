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
}
