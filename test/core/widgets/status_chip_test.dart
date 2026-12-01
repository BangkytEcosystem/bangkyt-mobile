import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('shows label and an icon for every tone', (tester) async {
    for (final tone in FeedbackTone.values) {
      await tester.pumpApp(StatusChip(label: 'Selesai', tone: tone));

      expect(find.text('Selesai'), findsOneWidget);
      expect(find.byType(Icon), findsOneWidget);
    }
  });
}
