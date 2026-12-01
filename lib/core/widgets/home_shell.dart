part of '_widgets.dart';

/// Scaffold with the bottom [NavBar] wrapped around the current tab.
/// Used as the builder of a go_router `ShellRoute`.
class HomeShell extends StatelessWidget {
  const HomeShell({required this.child, super.key});

  final Widget child;

  static const _tabs = [
    (
      location: '/',
      item: NavBarItem(
        label: 'Hari ini',
        icon: Icons.today_outlined,
        selectedIcon: Icons.today,
      ),
    ),
    (
      location: '/history',
      item: NavBarItem(
        label: 'Riwayat',
        icon: Icons.history,
        selectedIcon: Icons.history,
      ),
    ),
    (
      location: '/profile',
      item: NavBarItem(
        label: 'Profil',
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final index = _tabs.indexWhere((tab) => tab.location == location);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavBar(
        items: [for (final tab in _tabs) tab.item],
        currentIndex: index < 0 ? 0 : index,
        onTap: (i) => context.go(_tabs[i].location),
      ),
    );
  }
}
