part of '_widgets.dart';

class NavBarItem {
  const NavBarItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Bottom navigation with large icons and always-visible labels.
class NavBar extends StatelessWidget {
  const NavBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
    super.key,
  });

  final List<NavBarItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return NavigationBarTheme(
      data: NavigationBarThemeData(
        height: 80,
        backgroundColor: BaseColors.surface,
        indicatorColor: BaseColors.primary100,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 32,
            color: states.contains(WidgetState.selected)
                ? BaseColors.primary
                : BaseColors.textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => FontTheme.labelSmall.copyWith(
            fontSize: 16,
            color: states.contains(WidgetState.selected)
                ? BaseColors.primary
                : BaseColors.textSecondary,
          ),
        ),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon),
              label: item.label,
            ),
        ],
      ),
    );
  }
}
