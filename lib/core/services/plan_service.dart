import '../../models/plano_emagrecimento.dart';
import '../../services/api_client.dart';

class PlanServiceException implements Exception {
  final String message;

  const PlanServiceException(this.message);

  @override
  String toString() => message;
}

/// Servico responsavel por operacoes relacionadas a planos (TMB, historico).
class PlanService {
  final ApiClient _client;

  PlanService({
    ApiClient? client,
  }) : _client = client ?? ApiClient();

  String _apiErrorMessage(ApiException error) {
    final payload = error.payload;
    if (payload is Map<String, dynamic>) {
      final detail = payload['detail'];
      if (error.message == 'Erro interno' &&
          detail is String &&
          detail.trim().isNotEmpty) {
        return detail;
      }
    }

    return error.message;
  }

  Future<void> saveWeeklyPlan({
    required String email,
    required double peso,
    required double altura,
    required int idade,
    required String genero,
    required double fatorAtividade,
    required PlanoEmagrecimento plano,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    try {
      await _client.postJson(
        '/tmb',
        body: _buildPlanPayload(
          email: normalizedEmail,
          peso: peso,
          altura: altura,
          idade: idade,
          genero: genero,
          fatorAtividade: fatorAtividade,
          plano: plano,
        ),
      );
    } on ApiException catch (error) {
      throw PlanServiceException(_apiErrorMessage(error));
    }
  }

  Future<List<Map<String, dynamic>>> getHistory(String email) async {
    final effectiveId = _normalizeEmail(email);
    try {
      final decoded = await _client.getJson(
        '/tmb/${Uri.encodeComponent(effectiveId)}',
      );
      if (decoded is! List) return [];

      return decoded
          .whereType<Map>()
          .map((item) => item.map((k, v) => MapEntry('$k', v)))
          .toList();
    } on ApiException catch (error) {
      throw PlanServiceException(_apiErrorMessage(error));
    }
  }

  Future<void> updateHistoryItem({
    required int id,
    required String email,
    required double peso,
    required double altura,
    required int idade,
    required String genero,
    required double fatorAtividade,
    required PlanoEmagrecimento plano,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    try {
      await _client.putJson(
        '/tmb/history/$id',
        body: _buildPlanPayload(
          email: normalizedEmail,
          peso: peso,
          altura: altura,
          idade: idade,
          genero: genero,
          fatorAtividade: fatorAtividade,
          plano: plano,
        ),
      );
    } on ApiException catch (error) {
      throw PlanServiceException(_apiErrorMessage(error));
    }
  }

  Future<void> deleteHistoryItem({
    required int id,
    required String email,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    try {
      await _client.deleteJson(
        '/tmb/history/$id',
        body: {
          'user_uid': normalizedEmail,
          'user_email': normalizedEmail,
          'email': normalizedEmail,
        },
      );
    } on ApiException catch (error) {
      throw PlanServiceException(_apiErrorMessage(error));
    }
  }

  String _normalizeEmail(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.isEmpty) {
      throw const PlanServiceException('Usuario nao identificado.');
    }
    return normalized;
  }

  Map<String, dynamic> _buildPlanPayload({
    required String email,
    required double peso,
    required double altura,
    required int idade,
    required String genero,
    required double fatorAtividade,
    required PlanoEmagrecimento plano,
  }) {
    return {
      'user_uid': email,
      'user_email': email,
      'email': email,
      'peso': peso,
      'altura': altura,
      'idade': idade,
      'genero': genero,
      'fator_atividade': fatorAtividade,
      'resultado': plano.tmb,
      ...plano.toJson(),
      'plano_json': plano.toJson(),
    };
  }
}
