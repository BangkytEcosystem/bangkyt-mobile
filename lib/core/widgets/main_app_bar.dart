part of '_widgets.dart';

/// App bar with a [title] and an optional 56 dp back button. This build
/// shows no app name anywhere, so there is no wordmark.
class MainAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MainAppBar({
    required this.title,
    super.key,
    this.showBack = false,
    this.actions,
    this.onTitleLongPress,
  });

  final String title;
  final bool showBack;
  final List<Widget>? actions;

  /// Long-press on the title. Used for the hidden Test Mode entry, so it has
  /// no visible hint.
  final VoidCallback? onTitleLongPress;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      leadingWidth: 64,
      leading: showBack
          ? IconButton(
              tooltip: 'Kembali',
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
              icon: const Icon(Icons.arrow_back, size: 28),
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : null,
      centerTitle: false,
      title: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: onTitleLongPress,
        child: Text(
          title,
          style: FontTheme.titleLarge.copyWith(color: BaseColors.textPrimary),
        ),
      ),
      actions: actions,
    );
  }
}
