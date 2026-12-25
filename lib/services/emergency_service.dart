import '../config/app_config.dart';
import '../models/community.dart';
import '../models/json.dart';
import '../models/page_result.dart';
import 'api_client.dart';

class EmergencyService {
  EmergencyService(this._api);
  final ApiClient _api;

  Future<List<EmergencyAlert>> active() async =>
      toList(await _api.get('/api/emergency-alerts/active'), EmergencyAlert.fromJson);

  Future<PageResult<EmergencyAlert>> history({int page = 0}) async => PageResult.fromJson(
      await _api.get('/api/emergency-alerts', {'page': page, 'size': AppConfig.pageSize}), EmergencyAlert.fromJson);

  Future<void> send(Json body) => _api.post('/api/emergency-alerts', body);

  Future<void> resolve(String id) => _api.post('/api/emergency-alerts/$id/resolve');
}
