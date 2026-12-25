import '../models/auth.dart';
import 'api_client.dart';

class AuthService {
  AuthService(this._api);
  final ApiClient _api;

  Future<CheckResult> check(String identifier) async =>
      CheckResult.fromJson(await _api.publicPost('/api/auth/check', {'identifier': identifier}));

  Future<CodeSent> sendCode(String identifier) async =>
      CodeSent.fromJson(await _api.publicPost('/api/auth/send-code', {'identifier': identifier}));

  Future<AuthResult> setPassword(String identifier, String code, String newPassword) async =>
      AuthResult.fromJson(await _api.publicPost(
          '/api/auth/set-password', {'identifier': identifier, 'code': code, 'newPassword': newPassword}));

  Future<AuthResult> login(String identifier, String password) async => AuthResult.fromJson(
      await _api.publicPost('/api/auth/login', {'identifier': identifier, 'password': password}));

  Future<void> logout(String refreshToken) => _api.publicPost('/api/auth/logout', {'refreshToken': refreshToken});

  Future<void> logoutAll() => _api.post('/api/auth/logout-all');

  /// Returns the new access token, which works only for this society.
  Future<String> selectSociety(String societyId) async =>
      (await _api.post('/api/auth/select-society', {'societyId': societyId}))['accessToken'];
}
