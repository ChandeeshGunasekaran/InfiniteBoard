import 'package:flutter/material.dart';

class FFButtonOptions {
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? iconPadding;
  final Color? color;
  final TextStyle? textStyle;
  final double? elevation;
  final BorderSide? borderSide;
  final BorderRadius? borderRadius;

  const FFButtonOptions({
    this.width,
    this.height,
    this.padding,
    this.iconPadding,
    this.color,
    this.textStyle,
    this.elevation,
    this.borderSide,
    this.borderRadius,
  });
}

class FFButtonWidget extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final FFButtonOptions? options;
  final Widget? icon;

  const FFButtonWidget({
    Key? key,
    required this.text,
    required this.onPressed,
    this.options,
    this.icon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: options?.width,
      height: options?.height,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: options?.color ?? Colors.blue,
          elevation: options?.elevation ?? 0,
          padding:
              options?.padding ?? const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: options?.borderRadius ?? BorderRadius.circular(8.0),
            side: options?.borderSide ?? BorderSide.none,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null)
              Padding(
                padding: options?.iconPadding ?? EdgeInsets.zero,
                child: icon,
              ),
            Text(
              text,
              style: options?.textStyle ?? const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
