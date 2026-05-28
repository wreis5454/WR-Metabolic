import 'package:flutter/material.dart';

import '../theme/colors.dart';

class BrandLogo extends StatelessWidget {
  final double width;
  final double height;

  const BrandLogo({super.key, this.width = 170, this.height = 128});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark
        ? AppColors.logoBlue.withValues(alpha: 0.24)
        : AppColors.logoBlueDark.withValues(alpha: 0.12);

    return Center(
      child: Container(
        width: width,
        height: height,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              background,
              isDark
                  ? AppColors.darkSurfaceVariant
                  : AppColors.lightSurfaceVariant
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppColors.logoBlue.withValues(alpha: isDark ? 0.24 : 0.14),
              blurRadius: 20,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Image.asset(
          'assets/images/logo_wr_somente.png',
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
