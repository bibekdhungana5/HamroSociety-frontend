import '../config/app_config.dart';
import '../models/json.dart';
import '../models/member.dart';
import '../models/page_result.dart';
import 'api_client.dart';
import 'paging.dart';

class HouseholdService {
  HouseholdService(this._api);
  final ApiClient _api;

  Future<PageResult<Household>> list(
          {String? search, String? status, int page = 0, int size = AppConfig.pageSize}) async =>
      PageResult.fromJson(
          await _api.get('/api/households', {'search': search, 'status': status, 'page': page, 'size': size}),
          Household.fromJson);

  Future<List<Household>> all({String? status}) =>
      fetchAll((page, size) => list(status: status, page: page, size: size));

  Future<Household> get(String id) async => Household.fromJson(await _api.get('/api/households/$id'));

  Future<void> create(Json body) => _api.post('/api/households', body);

  Future<void> update(String id, Json body) => _api.put('/api/households/$id', body);

  Future<void> remove(String id) => _api.delete('/api/households/$id');
}
