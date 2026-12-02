import 'package:bangkyt/app.dart';
import 'package:bangkyt/features/test_mode/presentation/pages/_pages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('long-pressing the wordmark on Hari ini opens Test Mode', (
    tester,
  ) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    // A plain tap must not reveal it.
    await tester.tap(find.text('bangkyt'));
    await tester.pumpAndSettle();
    expect(find.byType(TestModePage), findsNothing);

    await tester.longPress(find.text('bangkyt'));
    await tester.pump();

    expect(find.byType(TestModePage), findsOneWidget);
    expect(find.text('Mode Uji'), findsOneWidget);
  });
}
