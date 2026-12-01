part of '_widgets.dart';

enum ButtonVariant { primary, secondary, danger }

enum ButtonStyleType { filled, outlined }

/// Primary action button. Height comes from the theme (56 dp minimum).
class MainButton extends StatelessWidget {
  const MainButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.leftIcon,
    this.variant = ButtonVariant.primary,
    this.styleType = ButtonStyleType.filled,
    this.isLoading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leftIcon;
  final ButtonVariant variant;
  final ButtonStyleType styleType;
  final bool isLoading;
  final bool expand;

  Color get _background => switch (variant) {
    ButtonVariant.primary => BaseColors.primary,
    ButtonVariant.secondary => BaseColors.secondary,
    ButtonVariant.danger => BaseColors.error,
  };

  Color get _onBackground => switch (variant) {
    ButtonVariant.primary => BaseColors.onPrimary,
    ButtonVariant.secondary => BaseColors.textPrimary,
    ButtonVariant.danger => BaseColors.onPrimary,
  };

  // Amber text on white is too faint, so outlined secondary uses a darker shade.
  Color get _outlineColor => switch (variant) {
    ButtonVariant.primary => BaseColors.primary,
    ButtonVariant.secondary => BaseColors.secondary800,
    ButtonVariant.danger => BaseColors.error,
  };

  @override
  Widget build(BuildContext context) {
    final isFilled = styleType == ButtonStyleType.filled;
    final foreground = isFilled ? _onBackground : _outlineColor;

    final child = isLoading
        ? SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 3, color: foreground),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leftIcon != null) ...[
                Icon(leftIcon, size: 24),
                const SizedBox(width: 8),
              ],
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          );

    final VoidCallback? effectiveOnPressed = isLoading ? null : onPressed;
    // Loading keeps the variant colors; only a truly disabled button goes
    // grey, and it looks the same for every variant.
    final isDisabled = onPressed == null && !isLoading;

    final button = isFilled
        ? FilledButton(
            onPressed: effectiveOnPressed,
            style: FilledButton.styleFrom(
              backgroundColor: _background,
              foregroundColor: _onBackground,
              disabledBackgroundColor: isLoading
                  ? _background
                  : BaseColors.border,
              disabledForegroundColor: isLoading
                  ? _onBackground
                  : BaseColors.textDisabled,
            ),
            child: child,
          )
        : OutlinedButton(
            onPressed: effectiveOnPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: _outlineColor,
              disabledForegroundColor: isLoading
                  ? _outlineColor
                  : BaseColors.textDisabled,
              side: BorderSide(
                color: isDisabled ? BaseColors.border : _outlineColor,
                width: 2,
              ),
            ),
            child: child,
          );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
