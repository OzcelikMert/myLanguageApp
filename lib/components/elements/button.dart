import 'package:material_ui/material_ui.dart';
import 'package:mylanguageapp/constants/theme.const.dart';

enum ComponentButtonSize { sm, md, lg }

class ComponentButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final VoidCallback onPressed;
  final Color? bgColor;
  final ButtonStyle? style;
  final bool? reverseIconAlign;
  final ComponentButtonSize? buttonSize;

  const ComponentButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.bgColor,
    this.style,
    this.reverseIconAlign,
    this.buttonSize,
  });

  double _getIconTextPadding() {
    double value = ThemeConst.paddings.md;
    if (buttonSize != null) {
      switch (buttonSize) {
        case ComponentButtonSize.lg:
          value = ThemeConst.paddings.lg;
          break;
        case ComponentButtonSize.sm:
          value = ThemeConst.paddings.sm;
          break;
        default:
          value = ThemeConst.paddings.md;
          break;
      }
    }
    return value;
  }

  double _getStyleVerticalPadding() {
    double value = ThemeConst.paddings.md;
    if (buttonSize != null) {
      switch (buttonSize) {
        case ComponentButtonSize.lg:
          value = ThemeConst.paddings.lg;
          break;
        case ComponentButtonSize.sm:
          value = ThemeConst.paddings.sm;
          break;
        default:
          value = ThemeConst.paddings.md;
          break;
      }
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        padding: EdgeInsets.symmetric(
          vertical: _getStyleVerticalPadding(),
          horizontal: ThemeConst.paddings.md,
        ),
        minimumSize: Size(double.infinity, 0),
        backgroundColor:
            bgColor ?? ThemeConst.colors.primary, // change button color here
        foregroundColor: ThemeConst.colors.light, // change text color here
      ).merge(style),
      child: icon != null
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                reverseIconAlign == true ? Text(text) : Icon(icon),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: _getIconTextPadding(),
                  ),
                ),
                reverseIconAlign == true ? Icon(icon) : Text(text),
              ],
            )
          : Text(text),
    );
  }
}
