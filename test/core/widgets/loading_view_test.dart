import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('shows a spinner and the optional message', (tester) async {
    await tester.pumpApp(const LoadingView(message: 'Menyiapkan kamera...'));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Menyiapkan kamera...'), findsOneWidget);
  });

  testWidgets('works without a message', (tester) async {
    await tester.pumpApp(const LoadingView());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(Text), findsNothing);
  });
}
