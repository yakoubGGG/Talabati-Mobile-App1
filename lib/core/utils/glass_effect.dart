import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class GlassEffect extends StatelessWidget {
  final Widget child;
  final double blur;
  final double opacity;
  final BorderRadiusGeometry? borderRadius;
  final bool borderEnabled;

  const GlassEffect({
    super.key,
    required this.child,
    this.blur = 20.0,
    this.opacity = 0.05,
    this.borderRadius,
    this.borderEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          decoration: BoxDecoration(
            color: isDark 
                ? Colors.white.withValues(alpha: opacity) 
                : Colors.white.withValues(alpha: opacity * 4), // Lighter glass in light mode
            borderRadius: borderRadius ?? BorderRadius.circular(24),
            border: borderEnabled 
                ? Border.all(
                    color: isDark 
                        ? Colors.white.withValues(alpha: 0.1) 
                        : AppColors.borderLight.withValues(alpha: 0.5),
                    width: 1.0,
                  )
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}
