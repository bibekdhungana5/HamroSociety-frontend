import '../config/app_config.dart';
import '../models/json.dart';
import '../models/member.dart';
import '../models/page_result.dart';
import 'api_client.dart';

class MemberService {
  MemberService(this._api);
  final ApiClient _api;

  Future<PageResult<Member>> list(
          {String? search, String? role, String? householdId, int page = 0, int size = AppConfig.pageSize}) async =>
      PageResult.fromJson(
          await _api.get('/api/members',
              {'search': search, 'role': role, 'householdId': householdId, 'page': page, 'size': size}),
          Member.fromJson);

  Future<PageResult<MemberSummary>> directory({String? search, int page = 0}) async => PageResult.fromJson(
      await _api.get('/api/members/directory', {'search': search, 'page': page, 'size': AppConfig.pageSize}),
      MemberSummary.fromJson);

  Future<Member> get(String id) async => Member.fromJson(await _api.get('/api/members/$id'));

  Future<Member> add(Json body) async => Member.fromJson(await _api.post('/api/members', body));

  Future<void> update(String id, Json body) => _api.put('/api/members/$id', body);

  Future<void> changeRole(String id, String role, String? position) =>
      _api.patch('/api/members/$id/role', {'role': role, 'committeePosition': position});

  Future<void> remove(String id) => _api.delete('/api/members/$id');
}
