import '../models/calculadora_tmb.dart';
import '../models/plano_emagrecimento.dart';

class TmbService {
  static const minPeso = 20.0;
  static const maxPeso = 350.0;
  static const minAltura = 80.0;
  static const maxAltura = 250.0;
  static const minIdade = 10;
  static const maxIdade = 120;
  static const minMetaPerdaSemanalKg = 0.1;
  static const maxMetaPerdaSemanalKg = 1.0;
  static const minMetaCaloricaDiaria = 1200.0;

  static double? parseDouble(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    final parsed = double.tryParse(normalized);
    return parsed?.isFinite == true ? parsed : null;
  }

  static int? parseInt(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) return null;
    return int.tryParse(normalized);
  }

  static bool dadosAntropometricosValidos({
    required double peso,
    required double altura,
    required int idade,
  }) {
    return peso >= minPeso &&
        peso <= maxPeso &&
        altura >= minAltura &&
        altura <= maxAltura &&
        idade >= minIdade &&
        idade <= maxIdade;
  }

  static double calcularTMB({
    required double peso,
    required double altura,
    required int idade,
    required String genero,
  }) {
    final calculadora = CalculadoraTMB(
      peso: peso,
      altura: altura,
      idade: idade,
      genero: genero,
      fatorAtividade: 1.2,
    );

    return calculadora.calcularTMB();
  }

  static PlanoEmagrecimento gerarPlano({
    required double peso,
    required double altura,
    required int idade,
    required String genero,
    required double fatorAtividade,
    required double metaPerdaSemanalKg,
  }) {
    if (!dadosAntropometricosValidos(
        peso: peso, altura: altura, idade: idade)) {
      throw ArgumentError('Use valores plausiveis para peso, altura e idade.');
    }
    if (!fatorAtividade.isFinite || fatorAtividade <= 0) {
      throw ArgumentError.value(fatorAtividade, 'fatorAtividade');
    }
    if (!metaPerdaSemanalKg.isFinite || metaPerdaSemanalKg <= 0) {
      throw ArgumentError.value(metaPerdaSemanalKg, 'metaPerdaSemanalKg');
    }

    final calculadora = CalculadoraTMB(
      peso: peso,
      altura: altura,
      idade: idade,
      genero: genero,
      fatorAtividade: fatorAtividade,
    );

    final tmb = calculadora.calcularTMB();
    final tdee = calculadora.calcularTDEE();
    final metaSemanalSegura = metaPerdaSemanalKg.clamp(
      minMetaPerdaSemanalKg,
      maxMetaPerdaSemanalKg,
    );
    final deficitDiarioBruto = (metaSemanalSegura * 7700) / 7;
    final deficitDiario = deficitDiarioBruto.clamp(250.0, 900.0).toDouble();
    final metaBruta = tdee - deficitDiario;
    final metaCaloricaDiaria =
        metaBruta < minMetaCaloricaDiaria ? minMetaCaloricaDiaria : metaBruta;

    final aguaMlDia = (peso * 35).roundToDouble();
    final exercicioMinutosSemanais = metaSemanalSegura <= 0.25
        ? 150
        : metaSemanalSegura <= 0.5
            ? 180
            : metaSemanalSegura <= 0.75
                ? 210
                : 240;
    final treinoForcaDias = metaSemanalSegura <= 0.5 ? 2 : 3;
    final proteinaGramasDia = (peso * 1.8);
    final gorduraGramasDia = (peso * 0.8);
    final caloriasProteina = proteinaGramasDia * 4;
    final caloriasGordura = gorduraGramasDia * 9;
    final carboidratosGramasDia =
        ((metaCaloricaDiaria - caloriasProteina - caloriasGordura) / 4)
            .clamp(0.0, double.infinity)
            .toDouble();

    final orientacoes = <String>[
      'Priorize proteina em todas as refeicoes.',
      'Monte o prato com vegetais, fibra e carboidratos em porcoes controladas.',
      'Evite calorias liquidas e ultraprocessados na rotina diaria.',
      'Mantenha pelo menos $exercicioMinutosSemanais minutos de atividade na semana.',
    ];

    final alerta = metaBruta < 1200
        ? 'Meta muito agressiva. Ajuste com acompanhamento profissional.'
        : 'Mantenha constancia e revise o plano semanalmente.';

    return PlanoEmagrecimento(
      tmb: tmb,
      tdee: tdee,
      deficitDiario: deficitDiario,
      metaCaloricaDiaria: metaCaloricaDiaria,
      metaPerdaSemanalKg: metaSemanalSegura.toDouble(),
      aguaMlDia: aguaMlDia,
      exercicioMinutosSemanais: exercicioMinutosSemanais,
      treinoForcaDias: treinoForcaDias,
      proteinaGramasDia: proteinaGramasDia,
      gorduraGramasDia: gorduraGramasDia,
      carboidratosGramasDia: carboidratosGramasDia,
      alerta: alerta,
      orientacoes: orientacoes,
    );
  }
}
