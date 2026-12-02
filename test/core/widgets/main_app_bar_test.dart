import 'package:bangkyt/core/themes/app_theme.dart';
import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app({required PreferredSizeWidget appBar}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(appBar: appBar),
  );
}

void main() {
  testWidgets('shows the wordmark when no title is given', (tester) async {
    await tester.pumpWidget(_app(appBar: const MainAppBar()));

    expect(find.text('bangkyt'), findsOneWidget);
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('shows the title instead of the wordmark', (tester) async {
    await tester.pumpWidget(_app(appBar: const MainAppBar(title: 'Latihan')));

    expect(find.text('Latihan'), findsOneWidget);
    expect(find.text('bangkyt'), findsNothing);
  });

  testWidgets('long-pressing the wordmark calls onLogoLongPress', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      _app(appBar: MainAppBar(onLogoLongPress: () => presses++)),
    );

    await tester.tap(find.text('bangkyt'));
    expect(presses, 0);

    await tester.longPress(find.text('bangkyt'));
    expect(presses, 1);
  });

  testWidgets('a title is not a long-press target', (tester) async {
    var presses = 0;
    await tester.pumpWidget(
      _app(
        appBar: MainAppBar(title: 'Latihan', onLogoLongPress: () => presses++),
      ),
    );

    await tester.longPress(find.text('Latihan'));

    expect(presses, 0);
  });

  testWidgets('back button pops the route', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(
                    appBar: MainAppBar(title: 'Detail', showBack: true),
                  ),
                ),
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    expect(find.text('Detail'), findsOneWidget);

    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    expect(find.text('Detail'), findsNothing);
  });
}
