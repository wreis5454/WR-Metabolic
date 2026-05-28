import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final Object? payload;

  const ApiException({
    required this.statusCode,
    required this.message,
    this.payload,
  });

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiClient {
  static const _timeout = Duration(seconds: 15);

  ApiClient({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = _resolveBaseUrl(baseUrl);

  final http.Client _client;
  final String _baseUrl;

  static String _resolveBaseUrl(String? explicitBaseUrl) {
    final envBaseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: '',
    ).trim();
    final selectedBaseUrl = (explicitBaseUrl ?? envBaseUrl).trim();

    if (selectedBaseUrl.isNotEmpty) {
      return selectedBaseUrl.replaceAll(RegExp(r'/+$'), '');
    }

    return 'https://mcclogistica.gtifadba.com.br/api';
  }

  Uri _uri(String path) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$_baseUrl$normalizedPath');
  }

  Map<String, String> get _jsonHeaders => const {
        'Content-Type': 'application/json',
      };

  Future<dynamic> getJson(String path) async {
    final response = await _client.get(_uri(path)).timeout(_timeout);
    return _decode(response);
  }

  Future<dynamic> postJson(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final response = await _client
        .post(
          _uri(path),
          headers: _jsonHeaders,
          body: jsonEncode(body ?? <String, dynamic>{}),
        )
        .timeout(_timeout);
    return _decode(response);
  }

  Future<dynamic> putJson(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final response = await _client
        .put(
          _uri(path),
          headers: _jsonHeaders,
          body: jsonEncode(body ?? <String, dynamic>{}),
        )
        .timeout(_timeout);
    return _decode(response);
  }

  Future<dynamic> deleteJson(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final request = http.Request('DELETE', _uri(path))
      ..headers.addAll(_jsonHeaders)
      ..body = jsonEncode(body ?? <String, dynamic>{});
    final streamed = await _client.send(request).timeout(_timeout);
    final response = await http.Response.fromStream(streamed);
    return _decode(response);
  }

  void close() => _client.close();

  dynamic _decode(http.Response response) {
    final decoded = _decodeBody(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = _extractMessage(decoded) ??
          response.reasonPhrase ??
          'Erro na requisicao';
      throw ApiException(
        statusCode: response.statusCode,
        message: message,
        payload: decoded,
      );
    }

    return decoded;
  }

  dynamic _decodeBody(String body) {
    if (body.isEmpty) return null;
    try {
      return jsonDecode(body);
    } catch (_) {
      return body;
    }
  }

  String? _extractMessage(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final message = decoded['message'] ?? decoded['error'];
      if (message is String && message.trim().isNotEmpty) {
        return message;
      }
    }

    return null;
  }
}
