import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? glowColor;
  final double glowIntensity;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.glowColor,
    this.glowIntensity = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final br = borderRadius ?? BorderRadius.circular(20);
    final glowC = glowColor ?? AppColors.cyan;

    return Container(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: glowIntensity > 0
            ? [
                BoxShadow(
                  color: glowC.withValues(alpha: glowIntensity * 0.3),
                  blurRadius: 20,
                  spreadRadius: -2,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding ?? const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: br,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.04),
                  Colors.white.withValues(alpha: 0.01),
                ],
              ),
              border: Border.all(
                color: glowIntensity > 0
                    ? glowC.withValues(alpha: 0.25)
                    : AppColors.borderGlass,
                width: 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
