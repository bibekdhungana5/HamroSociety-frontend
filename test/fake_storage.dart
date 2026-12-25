import 'package:hamro_society_app/services/token_storage.dart';

/// Keeps the tokens in memory, because tests have no phone.
class FakeStorage implements TokenStorage {
  String? refreshToken;
  String? societyId;

  @override
  Future<String?> readRefreshToken() async => refreshToken;
  @override
  Future<String?> readSocietyId() async => societyId;
  @override
  Future<void> saveRefreshToken(String token) async => refreshToken = token;
  @override
  Future<void> saveSocietyId(String? id) async => societyId = id;
  @override
  Future<void> clear() async => refreshToken = societyId = null;
}
