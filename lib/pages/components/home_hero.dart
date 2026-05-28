import 'package:flutter/material.dart';

class HomeHero extends StatelessWidget {
  final String email;
  final bool loading;
  final String? error;
  final int totalPlans;
  final double currentGoal;
  final double avgCalories;

  const HomeHero({
    super.key,
    required this.email,
    required this.loading,
    required this.error,
    required this.totalPlans,
    required this.currentGoal,
    required this.avgCalories,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
        // Layout legado mantido até a versão final do card.
        );
  }
}

class HeroPill extends StatelessWidget {
  final String label;
  final String value;

  const HeroPill({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
        // Layout legado mantido até a versão final do pill.
        );
  }
}
