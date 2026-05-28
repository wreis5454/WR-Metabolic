import 'dart:convert';

import 'package:http/http.dart' as http;

class NutritionService {
  static const appId = String.fromEnvironment('NUTRITIONIX_APP_ID');

  static const appKey = String.fromEnvironment('NUTRITIONIX_APP_KEY');

  static Future<Map<String, dynamic>> buscarAlimento(String alimento) async {
    final alimentoNormalizado = alimento.trim();

    if (alimentoNormalizado.isEmpty) {
      throw ArgumentError('Informe um alimento para pesquisar.');
    }

    if (appId.isEmpty || appKey.isEmpty) {
      throw StateError('Configure as credenciais da API Nutritionix.');
    }

    final response = await http
        .post(
          Uri.parse('https://trackapi.nutritionix.com/v2/natural/nutrients'),
          headers: {
            'x-app-id': appId,
            'x-app-key': appKey,
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'query': alimentoNormalizado}),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = _decodeBody(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map<String, dynamic>
          ? decoded['message'] ?? decoded['error'] ?? response.reasonPhrase
          : response.reasonPhrase;

      throw Exception('Erro ao buscar alimento: $message');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Resposta inválida da API Nutritionix.');
    }

    return decoded;
  }

  static dynamic _decodeBody(String body) {
    if (body.trim().isEmpty) return null;
    return jsonDecode(body);
  }
}
