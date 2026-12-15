import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class C {
  static const bg = Color(0xFF0A0A0A);
  static const surface = Color(0xFF141416);
  static const surface2 = Color(0xFF1C1C1E);
  static const border = Color(0xFF2C2C2E);
  static const green = Color(0xFF15C95D);
  static const blue = Color(0xFF0A84FF);
  static const red = Color(0xFFFF453A);
  static const orange = Color(0xFFFF9F0A);
  static const text = Color(0xFFFFFFFF);
  static const sub = Color(0xFF8E8E93);
  static const hint = Color(0xFF636366);
}

TextStyle ts(double size,
        {FontWeight w = FontWeight.w600,
        Color color = C.text,
        double? height,
        double? spacing}) =>
    GoogleFonts.ibmPlexSansArabic(
        fontSize: size,
        fontWeight: w,
        color: color,
        height: height,
        letterSpacing: spacing);

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: const ColorScheme.dark(
        primary: C.green, secondary: C.green, surface: C.surface, error: C.red),
    textTheme: GoogleFonts.ibmPlexSansArabicTextTheme(base.textTheme)
        .apply(bodyColor: C.text, displayColor: C.text),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textSelectionTheme: TextSelectionThemeData(
        cursorColor: C.green,
        selectionHandleColor: C.green,
        selectionColor: C.green.withAlpha(80)),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: C.green,
      scaffoldBackgroundColor: C.bg,
      textTheme: CupertinoTextThemeData(
        textStyle: ts(16, w: FontWeight.w500),
        actionTextStyle: ts(17, w: FontWeight.w700, color: C.green),
        pickerTextStyle: ts(20, w: FontWeight.w600),
      ),
    ),
  );
}
