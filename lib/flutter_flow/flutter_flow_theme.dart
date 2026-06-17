import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';

class FlutterFlowTheme {
  static FlutterFlowTheme of(BuildContext context) => FlutterFlowTheme();

  Color get primary => const Color(0xFF4B39EF);
  Color get secondary => const Color(0xFF39D2C0);
  Color get tertiary => const Color(0xFFEE8B60);
  Color get alternate => const Color(0xFFE0E3E7);
  Color get primaryText => const Color(0xFFFFFFFF);
  Color get secondaryText => const Color(0xFF95A1AC);
  Color get primaryBackground => const Color(0xFF1D2428);
  Color get secondaryBackground => const Color(0xFF14181B);
  Color get error => const Color(0xFFFF5963);

  TextStyle get bodyMedium =>
      const TextStyle(fontFamily: 'Inter', color: Colors.white, fontSize: 14.0);

  TextStyle get titleLarge => const TextStyle(
    fontFamily: 'Inter',
    color: Colors.white,
    fontSize: 22.0,
    fontWeight: FontWeight.w600,
  );
}

extension TextStyleHelper on TextStyle {
  TextStyle override({
    String? fontFamily,
    Color? color,
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    double? lineHeight,
  }) {
    return copyWith(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      height: lineHeight,
    );
  }
}
