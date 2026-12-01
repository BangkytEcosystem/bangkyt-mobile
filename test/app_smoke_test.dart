import 'package:bangkyt/app.dart';
import 'package:bangkyt/features/home/presentation/pages/_pages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App shows the home page', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
  });
}
