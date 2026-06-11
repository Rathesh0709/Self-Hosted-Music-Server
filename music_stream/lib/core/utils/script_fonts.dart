import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Picks a script-appropriate font for [text] so Tamil/Devanagari lyrics render
/// with proper glyphs instead of tofu boxes. Falls back to [base] (Plus Jakarta
/// Sans) for Latin and everything else.
///
/// Fonts are fetched/cached by the google_fonts package at runtime.
TextStyle scriptTextStyle(String text, TextStyle base) {
  for (final rune in text.runes) {
    // Tamil: U+0B80–U+0BFF
    if (rune >= 0x0B80 && rune <= 0x0BFF) {
      return GoogleFonts.notoSansTamil(textStyle: base);
    }
    // Devanagari: U+0900–U+097F (Hindi/Marathi etc.)
    if (rune >= 0x0900 && rune <= 0x097F) {
      return GoogleFonts.notoSansDevanagari(textStyle: base);
    }
  }
  return base;
}
