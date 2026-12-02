part of '_widgets.dart';

/// App bar showing the lowercase `bangkyt` wordmark, or a [title] on inner
/// screens, with an optional 56 dp back button.
class MainAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MainAppBar({
    super.key,
    this.title,
    this.showBack = false,
    this.actions,
    this.onLogoLongPress,
  });

  final String? title;
  final bool showBack;
  final List<Widget>? actions;

  /// Long-press on the wordmark (only shown when [title] is null). Used for
  /// the hidden Test Mode entry, so it has no visible hint.
  final VoidCallback? onLogoLongPress;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final isWordmark = title == null;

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
        onLongPress: isWordmark ? onLogoLongPress : null,
        child: Text(
          title ?? 'bangkyt',
          style: isWordmark
              ? FontTheme.headlineMedium.copyWith(
                  color: BaseColors.primary,
                  fontWeight: FontWeight.w800,
                )
              : FontTheme.titleLarge.copyWith(color: BaseColors.textPrimary),
        ),
      ),
      actions: actions,
    );
  }
}
