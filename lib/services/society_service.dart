import 'dart:typed_data';

import '../config/app_config.dart';
import '../models/auth.dart';
import '../models/json.dart';
import '../models/page_result.dart';
import '../models/society.dart';
import 'api_client.dart';

/// Registration by applicants, and the review by the developer.
class SocietyService {
  SocietyService(this._api);
  final ApiClient _api;

  Future<CodeSent> sendCode(String phone, String email) async => CodeSent.fromJson(
      await _api.publicPost('/api/society-registrations/send-code', {'phone': phone, 'email': email}));

  /// For a new person: creates the account and the request together.
  Future<void> register({
    required Map<String, String> person,
    required Map<String, String> society,
    required Uint8List pdf,
    required String fileName,
  }) =>
      _api.uploadPdf('/api/society-registrations',
          fields: {...person, for (final e in society.entries) 'society.${e.key}': e.value},
          bytes: pdf,
          fileName: fileName,
          withToken: false);

  /// For someone who is already logged in.
  Future<void> registerMine({required Map<String, String> society, required Uint8List pdf, required String fileName}) =>
      _api.uploadPdf('/api/society-registrations/mine', fields: society, bytes: pdf, fileName: fileName);

  Future<List<SocietyRequest>> myRequests() async =>
      toList(await _api.get('/api/society-registrations/mine'), SocietyRequest.fromJson);

  Future<PageResult<SocietyReview>> list({String? status, int page = 0, int size = AppConfig.pageSize}) async =>
      PageResult.fromJson(await _api.get('/api/developer/societies', {'status': status, 'page': page, 'size': size}),
          SocietyReview.fromJson);

  Future<SocietyReview> get(String id) async =>
      SocietyReview.fromJson(await _api.get('/api/developer/societies/$id'));

  Future<Uint8List> document(String id) => _api.download('/api/developer/societies/$id/document');

  Future<void> approve(String id) => _api.post('/api/developer/societies/$id/approve');

  Future<void> reject(String id, String reason) =>
      _api.post('/api/developer/societies/$id/reject', {'reason': reason});
}
