import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class VColors {
  static const ink = Color(0xFF0B1016);
  static const panel = Color(0xFF121A24);
  static const panel2 = Color(0xFF18222F);
  static const graticule = Color(0xFF233040);
  static const text = Color(0xFFE7EDF3);
  static const textDim = Color(0xFF8A99A8);
  static const textFaint = Color(0xFF5A6877);

  static const rise = Color(0xFF57E0C8);
  static const fall = Color(0xFFF4A95C);
  static const iris = Color(0xFF7E8DF5);

  static const lBinary = Color(0xFF7E8DF5);
  static const lMulti = Color(0xFFB57BE8);
  static const lNumeric = Color(0xFF4EC8C0);
  static const lExternal = Color(0xFFF4A95C);
  static const lEvent = Color(0xFF8A99A8);
  static const lNews = Color(0xFFEE7C92);
  static const resolved = Color(0xFF5EC98B);
}

abstract final class VSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class VRadius {
  static const card = 20.0;
  static const ctrl = 12.0;
  static const chip = 999.0;
}

abstract final class VMotion {
  static const fast = Duration(milliseconds: 180);
  static const sheet = Duration(milliseconds: 240);
  static const traceDraw = Duration(milliseconds: 700);
  static const ease = Cubic(0.22, 1, 0.36, 1);
}

TextStyle vUi(double size, {FontWeight w = FontWeight.w500, Color? c}) {
  return GoogleFonts.spaceGrotesk(
    fontSize: size,
    fontWeight: w,
    color: c ?? VColors.text,
  );
}

TextStyle vMono(double size, {FontWeight w = FontWeight.w500, Color? c}) {
  return GoogleFonts.ibmPlexMono(
    fontSize: size,
    fontWeight: w,
    color: c ?? VColors.text,
  );
}

TextStyle vRead(double size, {Color? c}) {
  return GoogleFonts.newsreader(
    fontSize: size,
    height: 1.6,
    color: c ?? VColors.text,
  );
}
