import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/providers/auth_provider.dart';
import '../core/providers/plan_provider.dart';
import '../core/theme/colors.dart';
import '../core/widgets/app_text_field.dart';
import '../core/widgets/async_action_button.dart';
import '../core/widgets/brand_scaffold.dart';
import '../models/plano_emagrecimento.dart';
import '../services/tmb_service.dart';

class TmbPage extends StatefulWidget {
  const TmbPage({super.key});

  @override
  State<TmbPage> createState() => _TmbPageState();
}

class _TmbPageState extends State<TmbPage> {
  final pesoCtrl = TextEditingController();
  final alturaCtrl = TextEditingController();
  final idadeCtrl = TextEditingController();

  String genero = 'Masculino';
  double fatorAtividade = 1.375;
  double metaPerdaSemanalKg = 0.5;

  static const _generos = <String>['Masculino', 'Feminino'];
  static const _atividades = <_Option<double>>[
    _Option(label: 'Leve', value: 1.375),
    _Option(label: 'Moderada', value: 1.55),
    _Option(label: 'Alta', value: 1.725),
  ];
  static const _metas = <_Option<double>>[
    _Option(label: '0,25 kg', value: 0.25),
    _Option(label: '0,50 kg', value: 0.50),
    _Option(label: '0,75 kg', value: 0.75),
    _Option(label: '1,00 kg', value: 1.00),
  ];

  Future<void> _calcular() async {
    final planProvider = context.read<PlanProvider>();
    final email = context.read<AuthProvider>().email;
    if (planProvider.loading) return;

    final p = TmbService.parseDouble(pesoCtrl.text);
    final a = TmbService.parseDouble(alturaCtrl.text);
    final i = TmbService.parseInt(idadeCtrl.text);

    if (p == null || a == null || i == null) {
      planProvider.setMessage('Informe valores validos.');
      return;
    }

    if (!TmbService.dadosAntropometricosValidos(
      peso: p,
      altura: a,
      idade: i,
    )) {
      planProvider
          .setMessage('Use valores plausiveis para peso, altura e idade.');
      return;
    }

    late final PlanoEmagrecimento novoPlano;
    try {
      novoPlano = TmbService.gerarPlano(
        peso: p,
        altura: a,
        idade: i,
        genero: genero,
        fatorAtividade: fatorAtividade,
        metaPerdaSemanalKg: metaPerdaSemanalKg,
      );
    } on ArgumentError catch (error) {
      planProvider.setMessage(error.message?.toString() ?? 'Dados invalidos.');
      return;
    }

    final saved = await planProvider.savePlan(
      email: email,
      peso: p,
      altura: a,
      idade: i,
      genero: genero,
      fatorAtividade: fatorAtividade,
      plano: novoPlano,
    );

    if (!mounted) return;

    planProvider.setCurrentPlan(novoPlano);
    planProvider.setMessage(
      saved
          ? 'Plano salvo com sucesso.'
          : 'Plano gerado, mas houve falha ao salvar no historico.',
    );
  }

  @override
  void dispose() {
    pesoCtrl.dispose();
    alturaCtrl.dispose();
    idadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plan = context.watch<PlanProvider>();
    final plano = plan.currentPlan;

    return BrandScaffold(
      appBar: AppBar(
        title: const Text('Calorie Tracker'),
        centerTitle: false,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.calendar_month_outlined),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeroCard(
              title: 'Tracker',
              subtitle:
                  'Metas semanais, macros e orientacoes nutricionais em um painel unico.',
              highlightedValue: plano != null
                  ? '${plano.metaCaloricaDiaria.toStringAsFixed(0)} kcal'
                  : 'Calcule para iniciar',
              accent: const Color(0xFF6CC8B2),
            ),
            const SizedBox(height: 14),
            if (plano != null) ...[
              _DashboardSummary(plano: plano),
              const SizedBox(height: 14),
              _MacroGrid(plano: plano),
              const SizedBox(height: 14),
              _MealsSection(plano: plano),
              const SizedBox(height: 14),
              _AdviceSection(plano: plano),
              const SizedBox(height: 14),
            ],
            _ControlPanel(
              loading: plan.loading,
              mensagem: plan.message,
              genero: genero,
              fatorAtividade: fatorAtividade,
              metaPerdaSemanalKg: metaPerdaSemanalKg,
              generos: _generos,
              atividades: _atividades,
              metas: _metas,
              peso: pesoCtrl,
              altura: alturaCtrl,
              idade: idadeCtrl,
              onGeneroChanged: (value) => setState(() => genero = value),
              onAtividadeChanged: (value) =>
                  setState(() => fatorAtividade = value),
              onMetaChanged: (value) =>
                  setState(() => metaPerdaSemanalKg = value),
              onGenerate: _calcular,
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String highlightedValue;
  final Color accent;

  const _HeroCard({
    required this.title,
    required this.subtitle,
    required this.highlightedValue,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF0B1220), Color(0xFF111B31)]
              : const [Color(0xFFF4F8FF), Color(0xFFE8FFF4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFDCE7F2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(Icons.restaurant_menu_outlined, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF5E6B76),
                          ),
                    ),
                  ],
                ),
              ),
              const _HeaderPill(text: 'Weekly'),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Seu foco agora',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDark
                      ? AppColors.textSecondary
                      : const Color(0xFF66737E),
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            highlightedValue,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF12212B),
                ),
          ),
        ],
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final String text;

  const _HeaderPill({required this.text});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : const Color(0xFFD8E3ED),
        ),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _DashboardSummary extends StatelessWidget {
  final PlanoEmagrecimento plano;

  const _DashboardSummary({required this.plano});

  @override
  Widget build(BuildContext context) {
    final target = plano.tdee <= 0 ? 1.0 : plano.tdee;
    final kcalFraction = (plano.metaCaloricaDiaria / target).clamp(0.0, 1.0);

    return _PaperCard(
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
                      'Tracker',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Resumo da meta diaria e consumo restante.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF5E6B76),
                          ),
                    ),
                  ],
                ),
              ),
              _RingProgress(
                value: kcalFraction,
                valueLabel: plano.metaCaloricaDiaria.toStringAsFixed(0),
                subtitle: 'kcal',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MiniMetric(
                  label: 'TMB',
                  value: plano.tmb.toStringAsFixed(0),
                  suffix: 'kcal',
                  tint: const Color(0xFF68CFA4),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniMetric(
                  label: 'TDEE',
                  value: plano.tdee.toStringAsFixed(0),
                  suffix: 'kcal',
                  tint: const Color(0xFF7E9BFF),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniMetric(
                  label: 'Deficit',
                  value: plano.deficitDiario.toStringAsFixed(0),
                  suffix: 'kcal',
                  tint: const Color(0xFFFFC97A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingProgress extends StatelessWidget {
  final double value;
  final String valueLabel;
  final String subtitle;

  const _RingProgress({
    required this.value,
    required this.valueLabel,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: 118,
      height: 118,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 118,
            height: 118,
            child: CircularProgressIndicator(
              value: value,
              strokeWidth: 12,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFE8EEF5),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFF6D8CFF)),
            ),
          ),
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              shape: BoxShape.circle,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  valueLabel,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? tint.withValues(alpha: 0.18)
            : tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tint.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isDark
                      ? AppColors.textSecondary
                      : const Color(0xFF5E6B76),
                ),
          ),
          const SizedBox(height: 8),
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

class _MacroGrid extends StatelessWidget {
  final PlanoEmagrecimento plano;

  const _MacroGrid({required this.plano});

  @override
  Widget build(BuildContext context) {
    final items = [
      _MacroCardData(
        label: 'Proteina',
        value: '${plano.proteinaGramasDia.toStringAsFixed(0)} g',
        accent: const Color(0xFF68CFA4),
        icon: Icons.fitness_center_outlined,
      ),
      _MacroCardData(
        label: 'Gordura',
        value: '${plano.gorduraGramasDia.toStringAsFixed(0)} g',
        accent: const Color(0xFF6D8CFF),
        icon: Icons.opacity_outlined,
      ),
      _MacroCardData(
        label: 'Carbo',
        value: '${plano.carboidratosGramasDia.toStringAsFixed(0)} g',
        accent: const Color(0xFFFFC97A),
        icon: Icons.bolt_outlined,
      ),
      _MacroCardData(
        label: 'Agua',
        value: '${(plano.aguaMlDia / 1000).toStringAsFixed(1)} L',
        accent: const Color(0xFF57C3E8),
        icon: Icons.water_drop_outlined,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;
        final children = items.map((item) => _MacroCard(data: item)).toList();

        if (isWide) {
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final child in children)
                SizedBox(
                  width: (constraints.maxWidth - 10) / 2,
                  child: child,
                ),
            ],
          );
        }

        return Column(
          children: [
            for (final child in children) ...[
              child,
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}

class _MacroCardData {
  final String label;
  final String value;
  final Color accent;
  final IconData icon;

  const _MacroCardData({
    required this.label,
    required this.value,
    required this.accent,
    required this.icon,
  });
}

class _MacroCard extends StatelessWidget {
  final _MacroCardData data;

  const _MacroCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurface.withValues(alpha: 0.96)
            : Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE3EAF1),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: data.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(data.icon, color: data.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.textSecondary
                            : const Color(0xFF66737E),
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  data.value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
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

class _MealsSection extends StatelessWidget {
  final PlanoEmagrecimento plano;

  const _MealsSection({required this.plano});

  @override
  Widget build(BuildContext context) {
    final meals = [
      _MealData(
        title: 'Cafe da manha',
        subtitle: 'Proteina, fibra e energia.',
        color: const Color(0xFF68CFA4),
        icon: Icons.breakfast_dining_outlined,
        kcal: (plano.metaCaloricaDiaria * 0.25).round(),
      ),
      _MealData(
        title: 'Almoco',
        subtitle: 'Prato principal equilibrado.',
        color: const Color(0xFF7E9BFF),
        icon: Icons.lunch_dining_outlined,
        kcal: (plano.metaCaloricaDiaria * 0.35).round(),
      ),
      _MealData(
        title: 'Lanche',
        subtitle: 'Opcao pratica e leve.',
        color: const Color(0xFFFFC97A),
        icon: Icons.local_cafe_outlined,
        kcal: (plano.metaCaloricaDiaria * 0.15).round(),
      ),
      _MealData(
        title: 'Jantar',
        subtitle: 'Mais leve e com boa saciedade.',
        color: const Color(0xFFB58BFF),
        icon: Icons.dinner_dining_outlined,
        kcal: (plano.metaCaloricaDiaria * 0.25).round(),
      ),
    ];

    return _PaperCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily meals',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 700;
              final cards = meals.map((meal) => _MealCard(meal: meal)).toList();

              if (isWide) {
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final card in cards)
                      SizedBox(
                        width: (constraints.maxWidth - 10) / 2,
                        child: card,
                      ),
                  ],
                );
              }

              return Column(
                children: [
                  for (final card in cards) ...[
                    card,
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MealData {
  final String title;
  final String subtitle;
  final Color color;
  final IconData icon;
  final int kcal;

  const _MealData({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.icon,
    required this.kcal,
  });
}

class _MealCard extends StatelessWidget {
  final _MealData meal;

  const _MealCard({required this.meal});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE3EAF1),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 94,
            height: 94,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  meal.color.withValues(alpha: 0.95),
                  meal.color.withValues(alpha: 0.55),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(24),
              ),
            ),
            child: Icon(meal.icon, color: Colors.white, size: 34),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meal.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    meal.subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? AppColors.textSecondary
                              : const Color(0xFF66737E),
                        ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        '${meal.kcal} kcal',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : const Color(0xFFF3F7FB),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Icon(
                          Icons.add,
                          size: 16,
                          color: isDark ? Colors.white : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdviceSection extends StatelessWidget {
  final PlanoEmagrecimento plano;

  const _AdviceSection({required this.plano});

  @override
  Widget build(BuildContext context) {
    return _PaperCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Plan tips',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          Text(
            plano.alerta,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          ...plano.orientacoes.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle_outline, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(item)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ControlPanel extends StatelessWidget {
  final bool loading;
  final String mensagem;
  final String genero;
  final double fatorAtividade;
  final double metaPerdaSemanalKg;
  final List<String> generos;
  final List<_Option<double>> atividades;
  final List<_Option<double>> metas;
  final TextEditingController peso;
  final TextEditingController altura;
  final TextEditingController idade;
  final ValueChanged<String> onGeneroChanged;
  final ValueChanged<double> onAtividadeChanged;
  final ValueChanged<double> onMetaChanged;
  final VoidCallback onGenerate;

  const _ControlPanel({
    required this.loading,
    required this.mensagem,
    required this.genero,
    required this.fatorAtividade,
    required this.metaPerdaSemanalKg,
    required this.generos,
    required this.atividades,
    required this.metas,
    required this.peso,
    required this.altura,
    required this.idade,
    required this.onGeneroChanged,
    required this.onAtividadeChanged,
    required this.onMetaChanged,
    required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    return _PaperCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Configure seu plano',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Escolha uma meta semanal coerente e gere um resumo claro.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF66737E),
                ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: generos
                .map(
                  (value) => ChoiceChip(
                    label: Text(value),
                    selected: genero == value,
                    onSelected: loading ? null : (_) => onGeneroChanged(value),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: peso,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            label: 'Peso (kg)',
            icon: Icons.monitor_weight_outlined,
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: altura,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            label: 'Altura (cm)',
            icon: Icons.height_outlined,
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: idade,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            label: 'Idade',
            icon: Icons.cake_outlined,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<double>(
            initialValue: fatorAtividade,
            decoration: const InputDecoration(
              labelText: 'Atividade',
              border: OutlineInputBorder(),
            ),
            items: atividades
                .map(
                  (item) => DropdownMenuItem(
                    value: item.value,
                    child: Text(item.label),
                  ),
                )
                .toList(),
            onChanged: loading
                ? null
                : (value) {
                    if (value == null) return;
                    onAtividadeChanged(value);
                  },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<double>(
            initialValue: metaPerdaSemanalKg,
            decoration: const InputDecoration(
              labelText: 'Meta semanal',
              border: OutlineInputBorder(),
            ),
            items: metas
                .map(
                  (item) => DropdownMenuItem(
                    value: item.value,
                    child: Text(item.label),
                  ),
                )
                .toList(),
            onChanged: loading
                ? null
                : (value) {
                    if (value == null) return;
                    onMetaChanged(value);
                  },
          ),
          const SizedBox(height: 16),
          AsyncActionButton(
            loading: loading,
            onPressed: loading ? null : onGenerate,
            label: 'Gerar plano',
            icon: Icons.auto_awesome,
          ),
          if (mensagem.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              mensagem,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurface.withValues(alpha: 0.96)
            : Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE1EAF2),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.28)
                : const Color(0xFFB8C9D8).withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _Option<T> {
  final String label;
  final T value;

  const _Option({required this.label, required this.value});
}
