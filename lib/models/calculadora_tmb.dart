class CalculadoraTMB {
  static const masculino = 'Masculino';
  static const feminino = 'Feminino';

  final double peso;
  final double altura;
  final int idade;
  final String genero;
  final double fatorAtividade;

  const CalculadoraTMB({
    required this.peso,
    required this.altura,
    required this.idade,
    required this.genero,
    required this.fatorAtividade,
  });

  void validar() {
    if (!peso.isFinite || peso < 20 || peso > 350) {
      throw ArgumentError.value(
          peso, 'peso', 'Informe um peso entre 20 e 350 kg.');
    }
    if (!altura.isFinite || altura < 80 || altura > 250) {
      throw ArgumentError.value(
        altura,
        'altura',
        'Informe uma altura entre 80 e 250 cm.',
      );
    }
    if (idade < 10 || idade > 120) {
      throw ArgumentError.value(
          idade, 'idade', 'Informe uma idade entre 10 e 120 anos.');
    }
    if (genero != masculino && genero != feminino) {
      throw ArgumentError.value(genero, 'genero', 'Genero invalido.');
    }
    if (!fatorAtividade.isFinite || fatorAtividade <= 0) {
      throw ArgumentError.value(
        fatorAtividade,
        'fatorAtividade',
        'Fator de atividade invalido.',
      );
    }
  }

  /// Calcula a Taxa Metabolica Basal (TMB) usando a formula de Mifflin-St Jeor.
  /// O parametro [fatorAtividade] nao e usado no calculo da TMB,
  /// apenas no TDEE.
  double calcularTMB() {
    validar();
    final base = (10 * peso) + (6.25 * altura) - (5 * idade);
    return genero == masculino ? base + 5 : base - 161;
  }

  /// Calcula o Gasto Energetico Total Diario (TDEE).
  double calcularTDEE() => calcularTMB() * fatorAtividade;
}
