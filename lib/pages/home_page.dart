import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/providers/auth_provider.dart';
import '../core/providers/plan_provider.dart';
import '../core/services/navigation_service.dart';
import '../core/theme/colors.dart';
import '../core/utils/app_utils.dart';
import '../core/widgets/brand_scaffold.dart';
import 'historico_page.dart';
import 'perfil_page.dart';
import 'tmb_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final email = context.read<AuthProvider>().email;
      if (email.isNotEmpty) {
        context.read<PlanProvider>().loadHistory(email);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final email = context.watch<AuthProvider>().email;
    final plan = context.watch<PlanProvider>();
    final latest = plan.history.take(7).toList().reversed.toList();
    final hasData = latest.isNotEmpty;
    final avgCalories = plan.averageMetric('meta_calorica_diaria');
    final avgWater = plan.averageMetric('agua_ml_dia');
    final latestCalories = hasData
        ? AppUtils.asDouble(
            latest.last['meta_calorica_diaria'] ?? latest.last['resultado'])
        : 0.0;

    return BrandScaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        centerTitle: false,
        actions: [
          PopupMenuButton<_HomeAction>(
            icon: const Icon(Icons.menu_rounded),
            onSelected: (action) {
              switch (action) {
                case _HomeAction.plano:
                  NavigationService.openPage(context, const TmbPage());
                  break;
                case _HomeAction.historico:
                  NavigationService.openPage(context, const HistoricoPage());
                  break;
                case _HomeAction.perfil:
                  NavigationService.openPage(context, const PerfilPage());
                  break;
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _HomeAction.plano,
                child: ListTile(
                  leading: Icon(Icons.auto_awesome_outlined),
                  title: Text('Plano semanal'),
                ),
              ),
              PopupMenuItem(
                value: _HomeAction.historico,
                child: ListTile(
                  leading: Icon(Icons.query_stats_outlined),
                  title: Text('Historico'),
                ),
              ),
              PopupMenuItem(
                value: _HomeAction.perfil,
                child: ListTile(
                  leading: Icon(Icons.settings_outlined),
                  title: Text('Perfil'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => plan.loadHistory(email),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _HomeHero(
              email: email,
              loading: plan.loading,
              erro: plan.errorMessage,
              totalPlanos: plan.history.length,
              metaAtual: latestCalories,
              mediaKcal: avgCalories,
            ),
            const SizedBox(height: 14),
            _KpiCard(
              loading: plan.loading,
              erro: plan.errorMessage,
              points: latest,
              averageCalories: avgCalories,
              averageWater: avgWater,
            ),
            const SizedBox(height: 14),
            _MenuGrid(
              onPlanoTap: () =>
                  NavigationService.openPage(context, const TmbPage()),
              onHistoricoTap: () =>
                  NavigationService.openPage(context, const HistoricoPage()),
              onPerfilTap: () =>
                  NavigationService.openPage(context, const PerfilPage()),
            ),
            const SizedBox(height: 14),
            _QuickStats(
              totalPlanos: plan.history.length,
              mediaCalorias: avgCalories,
              mediaAgua: avgWater,
              ultimaAtualizacao: hasData
                  ? AppUtils.formatDateFromTimestamp(latest.last['criado_em'])
                  : '-',
            ),
          ],
        ),
      ),
    );
  }
}

enum _HomeAction { plano, historico, perfil }

class _HomeHero extends StatelessWidget {
  final String email;
  final bool loading;
  final String? erro;
  final int totalPlanos;
  final double metaAtual;
  final double mediaKcal;

  const _HomeHero({
    required this.email,
    required this.loading,
    required this.erro,
    required this.totalPlanos,
    required this.metaAtual,
    required this.mediaKcal,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = AppColors.textInverse;
    final surface = Colors.white.withValues(alpha: 0.12);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.logoBlueDark.withValues(alpha: 0.28),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.auto_graph_rounded,
                    color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WR Metabolic',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: textColor,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: textColor.withValues(alpha: 0.88),
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _HeroPill(
                label: 'Planos',
                value: totalPlanos.toString(),
              ),
              _HeroPill(
                label: 'Meta atual',
                value: metaAtual > 0
                    ? '${metaAtual.toStringAsFixed(0)} kcal'
                    : '-',
              ),
              _HeroPill(
                label: 'Media',
                value: mediaKcal > 0
                    ? '${mediaKcal.toStringAsFixed(0)} kcal'
                    : '-',
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (loading)
            const LinearProgressIndicator(minHeight: 4, color: Colors.white)
          else if (erro != null)
            Text(
              erro!,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w700,
              ),
            )
          else
            Text(
              'Visão geral do seu ritmo de progresso, com métricas claras e foco no objetivo.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: textColor.withValues(alpha: 0.88),
                  ),
            ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.shield_outlined,
                  color: Theme.of(context).colorScheme.primary,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Dados organizados e prontos para decisão rápida.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: textColor.withValues(alpha: 0.92),
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final String label;
  final String value;

  const _HeroPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final bool loading;
  final String? erro;
  final List<Map<String, dynamic>> points;
  final double averageCalories;
  final double averageWater;

  const _KpiCard({
    required this.loading,
    required this.erro,
    required this.points,
    required this.averageCalories,
    required this.averageWater,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: AppColors.logoBlueDark.withValues(alpha: 0.07),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Progresso',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Calorias planejadas nas ultimas semanas',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
              _KpiBadge(
                label: 'Media kcal',
                value: averageCalories > 0
                    ? averageCalories.toStringAsFixed(0)
                    : '-',
                color: AppColors.logoBlue,
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 240,
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : (erro != null
                    ? Center(
                        child: Text(
                          erro!,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      )
                    : points.isEmpty
                        ? Center(
                            child: Text(
                              'Sem historico para exibir o progresso.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          )
                        : LineChart(_buildChartData(context, points))),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _KpiMini(
                  label: 'Ultima meta',
                  value: points.isNotEmpty
                      ? '${_extractCalories(points.last).toStringAsFixed(0)} kcal'
                      : '-',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiMini(
                  label: 'Agua media',
                  value: averageWater > 0
                      ? '${(averageWater / 1000).toStringAsFixed(1)} L'
                      : '-',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  double _extractCalories(Map<String, dynamic> item) {
    final value = item['meta_calorica_diaria'] ?? item['resultado'];
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  LineChartData _buildChartData(
      BuildContext context, List<Map<String, dynamic>> points) {
    final spots = <FlSpot>[];
    final labels = <String>[];
    final textColor =
        Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textSecondary;

    for (var i = 0; i < points.length; i++) {
      final item = points[i];
      final calories = _extractCalories(item);
      final label = AppUtils.formatDateFromTimestamp(item['criado_em']);
      spots.add(FlSpot(i.toDouble(), calories));
      labels.add(label);
    }

    if (spots.isEmpty) {
      return LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [],
      );
    }

    final minY = spots.map((e) => e.y).reduce((a, b) => a < b ? a : b);
    final maxY = spots.map((e) => e.y).reduce((a, b) => a > b ? a : b);
    final padding = ((maxY - minY) * 0.20).clamp(60.0, 180.0).toDouble();
    final interval = ((maxY - minY) / 4).clamp(80.0, 220.0);

    return LineChartData(
      minY: minY - padding,
      maxY: maxY + padding,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: interval,
        getDrawingHorizontalLine: (value) => FlLine(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.28),
          strokeWidth: 1,
        ),
      ),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 42,
            interval: interval,
            getTitlesWidget: (value, meta) {
              if ((value / interval).roundToDouble() != value / interval) {
                return const SizedBox.shrink();
              }
              return Text(
                value.toInt().toString(),
                style: TextStyle(fontSize: 10, color: textColor),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 28,
            interval: 1,
            getTitlesWidget: (value, meta) {
              final index = value.toInt();
              if (index < 0 || index >= labels.length) {
                return const SizedBox.shrink();
              }
              if (labels.length > 6 && index.isOdd) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  labels[index],
                  style: TextStyle(fontSize: 10, color: textColor),
                ),
              );
            },
          ),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          curveSmoothness: 0.3,
          barWidth: 4,
          color: AppColors.chartLine,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) {
              return FlDotCirclePainter(
                radius: 4,
                color: AppColors.chartLine,
                strokeWidth: 1.5,
                strokeColor: Theme.of(context).scaffoldBackgroundColor,
              );
            },
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [
                AppColors.chartFill.withValues(alpha: 0.22),
                AppColors.chartFill.withValues(alpha: 0.04)
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ],
      borderData: FlBorderData(show: false),
    );
  }
}

class _KpiBadge extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KpiBadge({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF5E6B76),
                ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _KpiMini extends StatelessWidget {
  final String label;
  final String value;

  const _KpiMini({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurfaceVariant.withValues(alpha: 0.92)
            : const Color(0xFFF8FBFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.10),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _MenuGrid extends StatelessWidget {
  final VoidCallback onPlanoTap;
  final VoidCallback onHistoricoTap;
  final VoidCallback onPerfilTap;

  const _MenuGrid({
    required this.onPlanoTap,
    required this.onHistoricoTap,
    required this.onPerfilTap,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _MenuItem(
        title: 'Plano semanal',
        subtitle: 'Metas e calorias',
        icon: Icons.auto_awesome_outlined,
        color: const Color(0xFF5CD6A4),
        onTap: onPlanoTap,
      ),
      _MenuItem(
        title: 'Historico',
        subtitle: 'Evolucao salva',
        icon: Icons.query_stats_outlined,
        color: const Color(0xFF6D8CFF),
        onTap: onHistoricoTap,
      ),
      _MenuItem(
        title: 'Perfil',
        subtitle: 'Conta e tema',
        icon: Icons.person_outline,
        color: const Color(0xFFFFC97A),
        onTap: onPerfilTap,
      ),
      _MenuItem(
        title: 'Atalhos',
        subtitle: 'Acesso rapido',
        icon: Icons.grid_view_rounded,
        color: const Color(0xFFB58BFF),
        onTap: onPlanoTap,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Menus',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 700;
            if (isWide) {
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final item in items)
                    SizedBox(
                      width: (constraints.maxWidth - 10) / 2,
                      child: _MenuCard(item: item),
                    ),
                ],
              );
            }

            return Column(
              children: [
                for (final item in items) ...[
                  _MenuCard(item: item),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MenuItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _MenuItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}

class _MenuCard extends StatelessWidget {
  final _MenuItem item;

  const _MenuCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: item.onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.10)),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: item.color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(item.icon, color: item.color, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item.subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right,
                color: Theme.of(context).colorScheme.primary),
          ],
        ),
      ),
    );
  }
}

class _QuickStats extends StatelessWidget {
  final int totalPlanos;
  final double mediaCalorias;
  final double mediaAgua;
  final String ultimaAtualizacao;

  const _QuickStats({
    required this.totalPlanos,
    required this.mediaCalorias,
    required this.mediaAgua,
    required this.ultimaAtualizacao,
  });

  @override
  Widget build(BuildContext context) {
    return _PaperCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Resumo',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MiniMetric(
                  label: 'Planos',
                  value: totalPlanos.toString(),
                  suffix: 'registrados',
                  tint: const Color(0xFF5CD6A4),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniMetric(
                  label: 'Media',
                  value: mediaCalorias > 0
                      ? mediaCalorias.toStringAsFixed(0)
                      : '-',
                  suffix: 'kcal',
                  tint: const Color(0xFF6D8CFF),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniMetric(
                  label: 'Agua',
                  value: mediaAgua > 0
                      ? (mediaAgua / 1000).toStringAsFixed(1)
                      : '-',
                  suffix: 'L',
                  tint: const Color(0xFF57C3E8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Ultima atualizacao: $ultimaAtualizacao',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}

class _PaperCard extends StatelessWidget {
  final Widget child;

  const _PaperCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final String suffix;
  final Color tint;

  const _MiniMetric({
    required this.label,
    required this.value,
    required this.suffix,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tint.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF5E6B76),
                ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          Text(suffix, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
