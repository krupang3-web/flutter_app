import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Core Palette ──────────────────────────────────────────────────────────
  // Light, soft background similar to the mobile mockup
  static const Color background   = Color(0xFFF3F6FB); // pale blue/grey
  static const Color surface      = Color(0xFFFFFFFF); // cards & main surfaces
  static const Color surfaceGlass = Color(0xFFFFFFFF); // keep solid on light UI

  // ── Accents ───────────────────────────────────────────────────────────────
  static const Color cyan         = Color(0xFF2E8CFF); // primary blue
  static const Color cyanDim      = Color(0xFF2563EB); // darker blue for gradients
  static const Color violet       = Color(0xFF818CF8);
  static const Color violetDim    = Color(0xFF6366F1);
  static const Color pink         = Color(0xFFF97373);

  // ── Text ─────────────────────────────────────────────────────────────────
  static const Color textPrimary  = Color(0xFF0F172A); // slate-900
  static const Color textSecondary= Color(0xFF64748B); // slate-500
  static const Color textMuted    = Color(0xFF9CA3AF); // slate-400

  // ── Semantic ─────────────────────────────────────────────────────────────
  static const Color success      = Color(0xFF22C55E);
  static const Color warning      = Color(0xFFF97316);
  static const Color danger       = Color(0xFFEF4444);

  // ── Borders ───────────────────────────────────────────────────────────────
  static const Color borderGlass  = Color(0x14000000); // subtle dark border
  static const Color borderCyan   = Color(0x1A2E8CFF); // blue/10

  // ── Glass style (use as BoxDecoration.color) ──────────────────────────────
  static const Color glassCyan    = Color(0x0F2E8CFF); // very soft blue tint
  static const Color glassWhite   = Color(0x08FFFFFF);

  // ── Gradients ─────────────────────────────────────────────────────────────
  static const LinearGradient cyanGradient = LinearGradient(
    colors: [cyan, violet],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient waveformGradient = LinearGradient(
    colors: [cyan, cyanDim],
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
  );

  static const LinearGradient bgGradient = LinearGradient(
    colors: [Color(0xFFE0ECFF), Color(0xFFF3F6FB)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
