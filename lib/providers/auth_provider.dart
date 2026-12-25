import 'package:flutter/foundation.dart';

import '../models/auth.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

enum AuthStatus { starting, offline, loggedOut, loggedIn }

/// Who is logged in, and in which society.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api, this._service) {
    _api.onSessionExpired = _clear;
  }

  final ApiClient _api;
  final AuthService _service;

  AuthStatus status = AuthStatus.starting;
  AppUser? user;
  List<SocietyOption> societies = [];
  SocietyOption? society;

  bool get isAdmin => society?.isAdmin ?? false;
  bool get isManager => society?.isManager ?? false;

  Future<void> start() async {
    status = AuthStatus.starting;
    notifyListeners();
    try {
      final result = await _api.refresh();
      result == null ? await _clear() : await _use(result);
    } on ApiException {
      status = AuthStatus.offline;
      notifyListeners();
    }
  }

  Future<CheckResult> check(String identifier) => _service.check(identifier);

  Future<CodeSent> sendCode(String identifier) => _service.sendCode(identifier);

  Future<void> login(String identifier, String password) async => _use(await _service.login(identifier, password));

  Future<void> setPassword(String identifier, String code, String password) async =>
      _use(await _service.setPassword(identifier, code, password));

  Future<void> selectSociety(SocietyOption option) async {
    _api.accessToken = await _service.selectSociety(option.societyId);
    await _api.storage.saveSocietyId(option.societyId);
    society = option;
    notifyListeners();
  }

  /// Loads the societies again, for example after a request was approved.
  Future<void> reload() async {
    final result = await _api.refresh();
    result == null ? await _clear() : await _use(result);
  }

  Future<void> logout() async {
    final token = await _api.storage.readRefreshToken();
    try {
      if (token != null) await _service.logout(token);
    } on ApiException {
      // The phone forgets the login even when the server cannot be reached
    }
    await _clear();
  }

  Future<void> logoutAll() async {
    await _service.logoutAll();
    await _clear();
  }

  Future<void> _use(AuthResult result) async {
    _api.accessToken = result.accessToken;
    await _api.storage.saveRefreshToken(result.refreshToken);
    await _api.storage.saveSocietyId(result.selectedSocietyId);
    user = result.user;
    societies = result.societies;
    society = societies.where((s) => s.societyId == result.selectedSocietyId).firstOrNull;
    status = AuthStatus.loggedIn;
    notifyListeners();
  }

  Future<void> _clear() async {
    _api.accessToken = null;
    await _api.storage.clear();
    user = null;
    society = null;
    societies = [];
    status = AuthStatus.loggedOut;
    notifyListeners();
  }
}
