import 'package:flutter/material.dart';

import '../theme/colors.dart';
import 'floating_bubbles.dart';

class BrandScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;

  const BrandScaffold({super.key, this.appBar, required this.body});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = isDark
        ? const [AppColors.darkBackground, AppColors.darkSurface]
        : const [AppColors.lightBackground, Color(0xFFEAF2FF)];

    return Scaffold(
      appBar: appBar,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: colors,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Opacity(
              opacity: isDark ? 0.72 : 0.54,
              child: const FloatingBubbles(),
            ),
          ),
          Positioned.fill(child: body),
        ],
      ),
    );
  }
}
