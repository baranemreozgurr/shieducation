import 'dart:ui' show FontVariation;
import 'package:flutter/material.dart';

/// Tasarım paleti (Figma "shieducation").
abstract final class C {
  static const bg = Color(0xFFF8F7FD);
  static const green = Color(0xFF117B37);
  static const greenDark = Color(0xFF00652B);
  static const greenSoft = Color(0xFFE6F5EA);
  static const greenSoft2 = Color(0xFFE3F2E5);
  static const greenBright = Color(0xFFCFFBD4);
  static const greenNotice = Color(0xFFD8F8E2);
  static const lav = Color(0xFFEFF0FF);
  static const lav2 = Color(0xFFDCE8FF);
  static const ink = Color(0xFF141925);
  static const sub = Color(0xFF485750);
  static const sub2 = Color(0xFF45544B);
  static const sub3 = Color(0xFF47544A);
  static const red = Color(0xFFB80018);
  static const redDark = Color(0xFFC00019);
  static const redSoft = Color(0xFFFDEAEA);
  static const redSoft2 = Color(0xFFFCE8E8);
  static const blue = Color(0xFF1F5FBF);
  static const blueSoft = Color(0xFFE3ECFF);
  static const line = Color(0xFFE4E7F2);
}

/// Inter yazı stili. Değişken font olduğu için ağırlık `fontVariations` ile verilir.
TextStyle tx(
  double size, {
  FontWeight w = FontWeight.w400,
  Color color = C.ink,
  double? h,
  double ls = 0,
}) =>
    TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: w,
      color: color,
      height: h,
      letterSpacing: ls,
      fontVariations: [FontVariation('wght', w.value.toDouble())],
    );

ThemeData appTheme() {
  final base = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: C.bg,
    fontFamily: 'Inter',
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.green,
      primary: C.green,
      surface: Colors.white,
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink),
    highlightColor: Colors.transparent,
  );
}
