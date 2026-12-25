import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hamro_society_app/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_storage.dart';

void main() {
  final auth = {
    'accessToken': 'new',
    'refreshToken': 'r2',
    'user': {'id': 'u1', 'fullName': 'Hari', 'phone': '98', 'platformRole': 'USER'},
    'societies': <Object>[],
  };
  http.Response json(int status, Object? data) =>
      http.Response(jsonEncode({'success': status < 400, 'message': 'msg', 'data': data}), status);

  test('calls that fail together refresh the token only once', () async {
    var refreshes = 0;
    final storage = FakeStorage()..refreshToken = 'r1';
    final api = ApiClient(
      storage: storage,
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/refresh') {
          refreshes++;
          return json(200, auth);
        }
        return request.headers['Authorization'] == 'Bearer new' ? json(200, 'ok') : json(401, null);
      }),
    )..accessToken = 'old';
    expect(await Future.wait([api.get('/a'), api.get('/b'), api.get('/c')]), ['ok', 'ok', 'ok']);
    expect(refreshes, 1);
    expect(storage.refreshToken, 'r2');
  });

  test('a refused refresh ends the session', () async {
    var ended = false;
    final storage = FakeStorage()..refreshToken = 'r1';
    final api = ApiClient(storage: storage, client: MockClient((_) async => json(401, null)))
      ..accessToken = 'old'
      ..onSessionExpired = () => ended = true;
    await expectLater(api.get('/a'), throwsA(isA<ApiException>()));
    expect(ended, true);
    expect(storage.refreshToken, isNull);
  });

  test('no internet keeps the login', () async {
    final storage = FakeStorage()..refreshToken = 'r1';
    final api = ApiClient(storage: storage, client: MockClient((_) async => throw http.ClientException('offline')));
    await expectLater(api.refresh(), throwsA(isA<ApiException>()));
    expect(storage.refreshToken, 'r1');
  });
}
