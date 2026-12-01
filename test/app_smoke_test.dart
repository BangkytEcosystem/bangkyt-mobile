import 'package:bangkyt/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App shows the home page', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.text('bangkyt'), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);
  });
}
