class PlanoEmagrecimento {
  final double tmb;
  final double tdee;
  final double deficitDiario;
  final double metaCaloricaDiaria;
  final double metaPerdaSemanalKg;
  final double aguaMlDia;
  final int exercicioMinutosSemanais;
  final int treinoForcaDias;
  final double proteinaGramasDia;
  final double gorduraGramasDia;
  final double carboidratosGramasDia;
  final String alerta;
  final List<String> orientacoes;

  PlanoEmagrecimento({
    required this.tmb,
    required this.tdee,
    required this.deficitDiario,
    required this.metaCaloricaDiaria,
    required this.metaPerdaSemanalKg,
    required this.aguaMlDia,
    required this.exercicioMinutosSemanais,
    required this.treinoForcaDias,
    required this.proteinaGramasDia,
    required this.gorduraGramasDia,
    required this.carboidratosGramasDia,
    required this.alerta,
    required List<String> orientacoes,
  }) : orientacoes = List.unmodifiable(orientacoes);

  Map<String, dynamic> toJson() {
    return {
      'tmb': tmb,
      'tdee': tdee,
      'deficit_diario': deficitDiario,
      'meta_calorica_diaria': metaCaloricaDiaria,
      'meta_perda_semanal_kg': metaPerdaSemanalKg,
      'agua_ml_dia': aguaMlDia,
      'exercicio_minutos_semanais': exercicioMinutosSemanais,
      'treino_forca_dias': treinoForcaDias,
      'proteina_gramas_dia': proteinaGramasDia,
      'gordura_gramas_dia': gorduraGramasDia,
      'carboidratos_gramas_dia': carboidratosGramasDia,
      'alerta': alerta,
      'orientacoes': orientacoes,
    };
  }
}
