import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('shows title and message without an action', (tester) async {
    await tester.pumpApp(
      const EmptyState(
        title: 'Belum ada latihan',
        message: 'Latihan hari ini akan muncul di sini.',
      ),
    );

    expect(find.text('Belum ada latihan'), findsOneWidget);
    expect(find.text('Latihan hari ini akan muncul di sini.'), findsOneWidget);
    expect(find.byType(MainButton), findsNothing);
  });

  testWidgets('action button fires onAction', (tester) async {
    var taps = 0;
    await tester.pumpApp(
      EmptyState(
        title: 'Belum ada latihan',
        actionLabel: 'Muat ulang',
        onAction: () => taps++,
      ),
    );

    await tester.tap(find.text('Muat ulang'));
    expect(taps, 1);
  });
}
