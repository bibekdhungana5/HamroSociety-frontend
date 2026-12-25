import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/app_config.dart';
import '../models/auth.dart';
import '../models/json.dart';
import 'token_storage.dart';

class ApiException implements Exception {
  final int status;
  final String message;
  final Map<String, String> errors;

  const ApiException(this.status, this.message, [this.errors = const {}]);

  @override
  String toString() => message;
}

/// The only class that talks HTTP. It adds the token, and refreshes it once on a 401.
class ApiClient {
  ApiClient({http.Client? client, TokenStorage? storage})
      : _http = client ?? http.Client(),
        storage = storage ?? TokenStorage();

  static const _timeout = Duration(seconds: 25);

  final http.Client _http;
  final TokenStorage storage;

  /// The access token stays only in memory. The refresh token is in secure storage.
  String? accessToken;
  void Function()? onSessionExpired;
  Future<AuthResult?>? _refreshing;

  Future<dynamic> get(String path, [Map<String, dynamic>? query]) => _json('GET', path, query: query);
  Future<dynamic> post(String path, [Object? body]) => _json('POST', path, body: body);
  Future<dynamic> put(String path, [Object? body]) => _json('PUT', path, body: body);
  Future<dynamic> patch(String path, [Object? body]) => _json('PATCH', path, body: body);
  Future<dynamic> delete(String path) => _json('DELETE', path);

  /// For login, code and refresh calls: no token and no retry.
  Future<dynamic> publicPost(String path, Object body) async =>
      _read(await _run(() => _request('POST', path, body: body, withToken: false)));

  Future<Uint8List> download(String path) async {
    final response = await _withRefresh(() => _request('GET', path));
    if (response.statusCode >= 400) _read(response);
    return response.bodyBytes;
  }

  Future<dynamic> uploadPdf(
    String path, {
    required Map<String, String> fields,
    required Uint8List bytes,
    required String fileName,
    bool withToken = true,
  }) async {
    http.BaseRequest build() {
      final request = http.MultipartRequest('POST', _uri(path));
      request.fields.addAll(fields);
      request.files.add(http.MultipartFile.fromBytes('document', bytes,
          filename: fileName, contentType: MediaType('application', 'pdf')));
      if (withToken && accessToken != null) request.headers['Authorization'] = 'Bearer $accessToken';
      return request;
    }

    return _read(withToken ? await _withRefresh(build) : await _run(build));
  }

  /// Returns null when the session is over. Calls that fail together share one refresh,
  /// because the backend accepts each refresh token only once.
  Future<AuthResult?> refresh() => _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<AuthResult?> _doRefresh() async {
    final token = await storage.readRefreshToken();
    if (token == null) return null;
    try {
      final data = await publicPost('/api/auth/refresh', {
        'refreshToken': token,
        'societyId': await storage.readSocietyId(),
      });
      final result = AuthResult.fromJson(data);
      accessToken = result.accessToken;
      await storage.saveRefreshToken(result.refreshToken);
      return result;
    } on ApiException catch (e) {
      // No internet or a server problem must not log the user out
      if (e.status == 0 || e.status >= 500) rethrow;
      accessToken = null;
      await storage.clear();
      return null;
    }
  }

  Future<dynamic> _json(String method, String path, {Map<String, dynamic>? query, Object? body}) async =>
      _read(await _withRefresh(() => _request(method, path, query: query, body: body)));

  Future<http.Response> _withRefresh(http.BaseRequest Function() build) async {
    final usedToken = accessToken;
    final response = await _run(build);
    if (response.statusCode != 401) return response;
    // Another call may have refreshed the token already
    if (accessToken == usedToken && await refresh() == null) {
      onSessionExpired?.call();
      return response;
    }
    return _run(build);
  }

  Future<http.Response> _run(http.BaseRequest Function() build) async {
    try {
      return await http.Response.fromStream(await _http.send(build()).timeout(_timeout)).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(0, 'The server is taking too long. Please try again');
    } on Exception {
      throw const ApiException(0, 'Cannot reach the server. Check your connection and try again');
    }
  }

  http.BaseRequest _request(String method, String path,
      {Map<String, dynamic>? query, Object? body, bool withToken = true}) {
    final request = http.Request(method, _uri(path, query));
    if (withToken && accessToken != null) request.headers['Authorization'] = 'Bearer $accessToken';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    return request;
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final values = <String, String>{
      for (final entry in (query ?? const {}).entries)
        if (entry.value != null && '${entry.value}'.isNotEmpty) entry.key: '${entry.value}',
    };
    return Uri.parse('${AppConfig.baseUrl}$path').replace(queryParameters: values.isEmpty ? null : values);
  }

  /// Every answer looks like {success, message, data, errors}. This gives back only "data".
  dynamic _read(http.Response response) {
    Json? json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes)) as Json;
    } catch (_) {
      json = null;
    }
    if (response.statusCode < 400 && json != null) return json['data'];
    final errors = (json?['errors'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? <String, String>{};
    throw ApiException(
        response.statusCode, json?['message'] as String? ?? 'Something went wrong. Please try again', errors);
  }
}
