import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the login safe on the phone.
class TokenStorage {
  static const _storage = FlutterSecureStorage();

  Future<String?> readRefreshToken() => _storage.read(key: 'refreshToken');
  Future<String?> readSocietyId() => _storage.read(key: 'societyId');

  Future<void> saveRefreshToken(String token) => _storage.write(key: 'refreshToken', value: token);
  Future<void> saveSocietyId(String? id) => _storage.write(key: 'societyId', value: id);

  Future<void> clear() async {
    await _storage.delete(key: 'refreshToken');
    await _storage.delete(key: 'societyId');
  }
}
