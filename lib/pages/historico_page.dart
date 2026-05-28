import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/providers/auth_provider.dart';
import '../core/providers/plan_provider.dart';
import '../core/utils/app_utils.dart';
import '../core/widgets/app_text_field.dart';
import '../core/widgets/brand_scaffold.dart';
import '../models/plano_emagrecimento.dart';
import '../services/tmb_service.dart';

class HistoricoPage extends StatefulWidget {
  const HistoricoPage({super.key});

  @override
  State<HistoricoPage> createState() => _HistoricoPageState();
}

class _HistoricoPageState extends State<HistoricoPage> {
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

  String _formatNumero(dynamic value, {int casas = 0}) {
    final numero = value is num ? value : num.tryParse('$value');
    if (numero == null) return '-';
    return numero.toStringAsFixed(casas);
  }

  String _formatData(dynamic value) {
    final millis = value is num ? value.toInt() : int.tryParse('$value');
    if (millis == null || millis <= 0) return '-';
    final dt = DateTime.fromMillisecondsSinceEpoch(millis);
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/${dt.year} $hh:$min';
  }

  Map<String, dynamic>? _decodePlano(Map<String, dynamic> item) {
    final raw = item['plano_json'];
    if (raw == null) return null;

    if (raw is Map<String, dynamic>) return raw;

    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {
        return null;
      }
    }

    return null;
  }

  Future<void> _editarItem(Map<String, dynamic> item) async {
    final plan = context.read<PlanProvider>();
    final email = context.read<AuthProvider>().email;
    final id = int.tryParse('${item['id']}') ?? 0;
    if (id <= 0 || email.isEmpty) return;

    final result = await showDialog<_HistoryEditResult>(
      context: context,
      builder: (_) => _EditHistoryDialog(
        item: item,
        generos: _generos,
        atividades: _atividades,
        metas: _metas,
      ),
    );

    if (result == null || !mounted) return;

    final ok = await plan.updatePlan(
      id: id,
      email: email,
      peso: result.peso,
      altura: result.altura,
      idade: result.idade,
      genero: result.genero,
      fatorAtividade: result.fatorAtividade,
      plano: result.plano,
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Plano atualizado com sucesso.'
              : 'Nao foi possivel atualizar agora.',
        ),
      ),
    );
  }

  Future<void> _excluirItem(Map<String, dynamic> item) async {
    final plan = context.read<PlanProvider>();
    final email = context.read<AuthProvider>().email;
    final id = int.tryParse('${item['id']}') ?? 0;
    if (id <= 0 || email.isEmpty) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Excluir plano'),
          content: const Text(
            'Esse registro sera removido permanentemente do historico.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmar != true) return;

    final ok = await plan.deletePlan(id: id, email: email);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Plano excluido com sucesso.'
              : 'Nao foi possivel excluir agora.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plan = context.watch<PlanProvider>();
    final lista = plan.history;
    final loading = plan.loading;
    final erro = plan.errorMessage;
    final theme = Theme.of(context);

    Widget content;

    if (loading) {
      content = const Expanded(
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (erro != null) {
      content = Expanded(child: Center(child: Text(erro)));
    } else if (lista.isEmpty) {
      content = const Expanded(
        child: Center(child: Text('Nenhum historico encontrado')),
      );
    } else {
      content = Expanded(
        child: ListView.separated(
          itemCount: lista.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final item = lista[index];
            final plano = _decodePlano(item);
            final resultado = AppUtils.asDouble(item['resultado']);
            final dataReferencia = item['atualizado_em'] ?? item['criado_em'];

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surface
                    .withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.10),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .primary
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.timeline_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${resultado.toStringAsFixed(0)} kcal',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Plano salvo em ${_formatData(dataReferencia)}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') {
                            _editarItem(item);
                          } else if (value == 'delete') {
                            _excluirItem(item);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Text('Editar'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Excluir'),
                          ),
                        ],
                      ),
                      _ChipLabel(
                        text: _formatNumero(
                          item['meta_perda_semanal_kg'],
                          casas: 2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _ProgressLine(
                    label: 'Meta calorica',
                    value:
                        '${_formatNumero(item['meta_calorica_diaria'])} kcal',
                    accent: const Color(0xFF4F46E5),
                  ),
                  _ProgressLine(
                    label: 'Agua',
                    value: '${_formatNumero(item['agua_ml_dia'])} ml',
                    accent: const Color(0xFF38BDF8),
                  ),
                  _ProgressLine(
                    label: 'Exercicio',
                    value:
                        '${_formatNumero(item['exercicio_minutos_semanais'])} min/sem',
                    accent: const Color(0xFF14B8A6),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SmallTag(text: 'TMB ${_formatNumero(item['tmb'])}'),
                      _SmallTag(text: 'TDEE ${_formatNumero(item['tdee'])}'),
                      _SmallTag(
                        text:
                            'Prot ${_formatNumero(item['proteina_gramas_dia'])}g',
                      ),
                    ],
                  ),
                  if (plano != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      plano['alerta']?.toString() ?? '',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      );
    }

    return BrandScaffold(
      appBar: AppBar(title: const Text('Historico')),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeroHeader(
              title: 'Planos salvos',
              subtitle:
                  'Visualizacao direta do historico com foco em metas, calorias e aderencia semanal.',
            ),
            const SizedBox(height: 14),
            content,
          ],
        ),
      ),
    );
  }
}

class _HistoryEditResult {
  final double peso;
  final double altura;
  final int idade;
  final String genero;
  final double fatorAtividade;
  final PlanoEmagrecimento plano;

  const _HistoryEditResult({
    required this.peso,
    required this.altura,
    required this.idade,
    required this.genero,
    required this.fatorAtividade,
    required this.plano,
  });
}

class _EditHistoryDialog extends StatefulWidget {
  final Map<String, dynamic> item;
  final List<String> generos;
  final List<_Option<double>> atividades;
  final List<_Option<double>> metas;

  const _EditHistoryDialog({
    required this.item,
    required this.generos,
    required this.atividades,
    required this.metas,
  });

  @override
  State<_EditHistoryDialog> createState() => _EditHistoryDialogState();
}

class _EditHistoryDialogState extends State<_EditHistoryDialog> {
  late final TextEditingController _pesoCtrl;
  late final TextEditingController _alturaCtrl;
  late final TextEditingController _idadeCtrl;
  late String _genero;
  late double _fatorAtividade;
  late double _metaPerdaSemanalKg;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _pesoCtrl = TextEditingController(
      text: _formatDialogNumber(item['peso'], decimalPlaces: 1),
    );
    _alturaCtrl = TextEditingController(
      text: _formatDialogNumber(item['altura'], decimalPlaces: 1),
    );
    _idadeCtrl = TextEditingController(
      text: _formatDialogNumber(item['idade']),
    );
    _genero = (item['genero']?.toString().isNotEmpty ?? false)
        ? item['genero'].toString()
        : widget.generos.first;
    _fatorAtividade = _closestOptionValue(
      _positiveDoubleFromItem(
        item,
        'fator_atividade',
        widget.atividades.first.value,
      ),
      widget.atividades,
    );
    _metaPerdaSemanalKg = _closestOptionValue(
      _positiveDoubleFromItem(
        item,
        'meta_perda_semanal_kg',
        widget.metas.first.value,
      ),
      widget.metas,
    );
  }

  @override
  void dispose() {
    _pesoCtrl.dispose();
    _alturaCtrl.dispose();
    _idadeCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final peso = TmbService.parseDouble(_pesoCtrl.text);
    final altura = TmbService.parseDouble(_alturaCtrl.text);
    final idade = TmbService.parseInt(_idadeCtrl.text);

    if (peso == null ||
        altura == null ||
        idade == null ||
        !TmbService.dadosAntropometricosValidos(
          peso: peso,
          altura: altura,
          idade: idade,
        )) {
      setState(() {
        _errorMessage = 'Use valores plausiveis para peso, altura e idade.';
      });
      return;
    }

    late final PlanoEmagrecimento novoPlano;
    try {
      novoPlano = TmbService.gerarPlano(
        peso: peso,
        altura: altura,
        idade: idade,
        genero: _genero,
        fatorAtividade: _fatorAtividade,
        metaPerdaSemanalKg: _metaPerdaSemanalKg,
      );
    } on ArgumentError catch (error) {
      setState(() {
        _errorMessage = error.message?.toString() ?? 'Dados invalidos.';
      });
      return;
    }

    Navigator.of(context).pop(
      _HistoryEditResult(
        peso: peso,
        altura: altura,
        idade: idade,
        genero: _genero,
        fatorAtividade: _fatorAtividade,
        plano: novoPlano,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      title: const Text('Editar plano'),
      content: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: _pesoCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                label: 'Peso (kg)',
                icon: Icons.monitor_weight_outlined,
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _alturaCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                label: 'Altura (cm)',
                icon: Icons.height_outlined,
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _idadeCtrl,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                label: 'Idade',
                icon: Icons.cake_outlined,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.generos
                    .map(
                      (value) => ChoiceChip(
                        label: Text(value),
                        selected: _genero == value,
                        selectedColor: Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: isDark ? 0.24 : 0.14),
                        onSelected: (_) => setState(() => _genero = value),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<double>(
                initialValue: _fatorAtividade,
                decoration: const InputDecoration(
                  labelText: 'Atividade',
                  border: OutlineInputBorder(),
                ),
                items: widget.atividades
                    .map(
                      (item) => DropdownMenuItem(
                        value: item.value,
                        child: Text(item.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _fatorAtividade = value);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<double>(
                initialValue: _metaPerdaSemanalKg,
                decoration: const InputDecoration(
                  labelText: 'Meta semanal',
                  border: OutlineInputBorder(),
                ),
                items: widget.metas
                    .map(
                      (item) => DropdownMenuItem(
                        value: item.value,
                        child: Text(item.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _metaPerdaSemanalKg = value);
                },
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

class _HeroHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _HeroHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.84),
                ),
          ),
        ],
      ),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _ProgressLine({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              Text(value, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: 0.78,
              minHeight: 7,
              backgroundColor:
                  Theme.of(context).dividerColor.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipLabel extends StatelessWidget {
  final String text;

  const _ChipLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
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

class _SmallTag extends StatelessWidget {
  final String text;

  const _SmallTag({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.10),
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

class _Option<T> {
  final String label;
  final T value;

  const _Option({
    required this.label,
    required this.value,
  });
}

String _formatDialogNumber(dynamic value, {int decimalPlaces = 0}) {
  final number = value is num ? value : num.tryParse('$value');
  if (number == null) return '';
  return number.toStringAsFixed(decimalPlaces);
}

double _positiveDoubleFromItem(
  Map<String, dynamic> item,
  String key,
  double fallback,
) {
  final parsed = AppUtils.asDouble(item[key]);
  return parsed > 0 ? parsed : fallback;
}

double _closestOptionValue(double value, List<_Option<double>> options) {
  if (options.isEmpty) return value;
  return options.reduce((current, next) {
    final currentDistance = (current.value - value).abs();
    final nextDistance = (next.value - value).abs();
    return nextDistance < currentDistance ? next : current;
  }).value;
}
