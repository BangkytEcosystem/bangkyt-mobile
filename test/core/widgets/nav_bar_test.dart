import 'package:bangkyt/core/themes/app_theme.dart';
import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _items = [
  NavBarItem(
    label: 'Hari ini',
    icon: Icons.today_outlined,
    selectedIcon: Icons.today,
  ),
  NavBarItem(
    label: 'Riwayat',
    icon: Icons.history,
    selectedIcon: Icons.history,
  ),
];

void main() {
  testWidgets('shows every label and reports the tapped index', (tester) async {
    int? tapped;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          bottomNavigationBar: NavBar(
            items: _items,
            currentIndex: 0,
            onTap: (i) => tapped = i,
          ),
        ),
      ),
    );

    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    await tester.tap(find.text('Riwayat'));
    expect(tapped, 1);
  });

  testWidgets('destinations are at least 56 dp tall', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          bottomNavigationBar: NavBar(
            items: _items,
            currentIndex: 0,
            onTap: (_) {},
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(NavigationDestination).first).height,
      greaterThanOrEqualTo(56),
    );
  });
}
