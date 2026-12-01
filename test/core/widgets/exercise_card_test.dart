import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('shows title, subtitle and status, and fires onTap', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpApp(
      ExerciseCard(
        title: 'Angkat Lengan ke Depan',
        subtitle: '10 pengulangan',
        statusLabel: 'Belum mulai',
        onTap: () => taps++,
      ),
    );

    expect(find.text('Angkat Lengan ke Depan'), findsOneWidget);
    expect(find.text('10 pengulangan'), findsOneWidget);
    expect(find.text('Belum mulai'), findsOneWidget);
    await tester.tap(find.byType(ExerciseCard));
    expect(taps, 1);
  });

  testWidgets('omits the status chip when no label is given', (tester) async {
    await tester.pumpApp(
      ExerciseCard(
        title: 'Tekuk Siku',
        subtitle: '8 pengulangan',
        onTap: () {},
      ),
    );

    expect(find.byType(StatusChip), findsNothing);
  });

  testWidgets('is at least 56 dp tall', (tester) async {
    await tester.pumpApp(
      ExerciseCard(
        title: 'Tekuk Siku',
        subtitle: '8 pengulangan',
        onTap: () {},
      ),
    );

    expect(
      tester.getSize(find.byType(ExerciseCard)).height,
      greaterThanOrEqualTo(56),
    );
  });
}
