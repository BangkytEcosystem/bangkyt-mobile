import 'package:bangkyt/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('bottom nav switches between tabs', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    expect(find.text('Belum tersedia'), findsNothing);

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Belum tersedia'), findsOneWidget);

    await tester.tap(find.text('Hari ini'));
    await tester.pumpAndSettle();
    expect(find.text('Belum tersedia'), findsNothing);
  });
}
