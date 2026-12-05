import 'dart:convert';

import 'package:http/http.dart' as http;

class ServerException extends FormatException {
  const ServerException(this.status, String message) : super(message);
  final int status;
}

/// Only the authenticated NOVA server can select and reach an Ollama endpoint.
class AiClient {
  AiClient({http.Client? client, Uri? origin, this.nativeSession = false})
    : _client = client ?? http.Client(),
      _origin = origin ?? Uri.base;
  final http.Client _client;
  final Uri _origin;
  final bool nativeSession;
  String _cookie = '';
  Uri get origin => _origin;
  String get sessionCookie => _cookie;

  void restoreSession(String cookie) {
    if (!nativeSession ||
        _origin.scheme != 'https' ||
        _origin.userInfo.isNotEmpty ||
        !RegExp(r'^nova_session=[A-Za-z0-9_-]+$').hasMatch(cookie)) {
      throw const FormatException('Sessão salva inválida. Entre novamente.');
    }
    _cookie = cookie;
  }

  AiClient copySession() {
    final copy = AiClient(origin: _origin, nativeSession: true);
    copy.restoreSession(_cookie);
    return copy;
  }

  Future<Map<String, dynamic>> account() => _request('/api/me');
  Future<Map<String, dynamic>> workspace([Map<String, dynamic>? data]) =>
      _request('/api/workspace', data);

  Future<void> login(
    String username,
    String password, {
    bool register = false,
    bool remember = false,
  }) async {
    if (!nativeSession ||
        _origin.scheme != 'https' ||
        _origin.host.isEmpty ||
        _origin.userInfo.isNotEmpty) {
      throw const FormatException('Use um servidor NOVA com HTTPS válido.');
    }
    await _request(register ? '/api/register' : '/api/login', {
      'username': username,
      'password': password,
      'remember': remember,
    });
    if (_cookie.isEmpty) {
      throw const FormatException('O servidor não criou uma sessão.');
    }
  }

  Future<void> logout() async {
    try {
      await _request('/api/logout', {}).timeout(const Duration(seconds: 8));
    } finally {
      _cookie = '';
    }
  }

  Future<Map<String, dynamic>> _request(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final request = http.Request(
      body == null ? 'GET' : 'POST',
      _origin.resolve(path),
    );
    request.followRedirects = false;
    if (nativeSession) {
      request.headers['Origin'] = _origin.origin;
      if (_cookie.isNotEmpty) request.headers['Cookie'] = _cookie;
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final response = await _client
        .send(request)
        .timeout(Duration(seconds: path == '/api/ai' ? 190 : 75));
    final bytes = <int>[];
    await for (final chunk in response.stream.timeout(
      Duration(seconds: path == '/api/ai' ? 190 : 15),
    )) {
      if (bytes.length + chunk.length >
          (path == '/api/workspace' ? 8000000 : 200000)) {
        throw const FormatException('Resposta muito grande.');
      }
      bytes.addAll(chunk);
    }
    final data = jsonDecode(utf8.decode(bytes));
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Resposta inválida do servidor.');
    }
    if (response.statusCode != 200) {
      throw ServerException(
        response.statusCode,
        data['error'] is String
            ? data['error'] as String
            : 'Servidor indisponível.',
      );
    }
    if (nativeSession && (path == '/api/login' || path == '/api/register')) {
      final value = response.headers['set-cookie'] ?? '';
      final match = RegExp(r'(?:^|,\s*)nova_session=([A-Za-z0-9_-]+)')
          .firstMatch(value);
      _cookie = match == null ? '' : 'nova_session=${match.group(1)}';
    }
    return data;
  }

  Future<List<String>> models() async {
    final data = await _request('/api/models')
        .timeout(const Duration(seconds: 12));
    if (data['models'] is! List) {
      throw const FormatException('Lista de modelos inválida.');
    }
    return (data['models'] as List).whereType<String>().toList();
  }

  Future<String> chat(
    List<Map<String, String>> history, {
    String model = '',
    String context = '',
  }) async {
    final data = await _request('/api/ai', {
      'messages': history,
      'model': model,
      'context': context,
    });
    if (data['response'] is! String ||
        (data['response'] as String).trim().isEmpty) {
      throw const FormatException('O modelo não retornou texto.');
    }
    return data['response'] as String;
  }

  void close() {
    _cookie = '';
    _client.close();
  }
}
