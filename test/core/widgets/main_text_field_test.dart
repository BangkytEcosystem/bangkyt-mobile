import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('shows the label and reports typed text', (tester) async {
    String? latest;
    await tester.pumpApp(
      MainTextField(label: 'Kode pasien', onChanged: (v) => latest = v),
    );

    expect(find.text('Kode pasien'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'P-001');
    expect(latest, 'P-001');
  });

  testWidgets('field is at least 56 dp tall', (tester) async {
    await tester.pumpApp(const MainTextField(label: 'Kode pasien'));

    final height = tester.getSize(find.byType(TextFormField)).height;
    expect(height, greaterThanOrEqualTo(56));
  });

  testWidgets('obscured field can be revealed', (tester) async {
    await tester.pumpApp(
      const MainTextField(label: 'Sandi', obscureText: true),
    );

    EditableText editable() =>
        tester.widget<EditableText>(find.byType(EditableText));

    expect(editable().obscureText, isTrue);
    await tester.tap(find.byType(IconButton));
    await tester.pump();
    expect(editable().obscureText, isFalse);
  });
}
