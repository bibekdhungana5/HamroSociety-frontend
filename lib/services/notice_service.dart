import '../config/app_config.dart';
import '../models/community.dart';
import '../models/json.dart';
import '../models/page_result.dart';
import 'api_client.dart';

class NoticeService {
  NoticeService(this._api);
  final ApiClient _api;

  Future<PageResult<Notice>> feed({int page = 0, int size = AppConfig.pageSize}) async =>
      PageResult.fromJson(await _api.get('/api/notices', {'page': page, 'size': size}), Notice.fromJson);

  Future<PageResult<Notice>> all({String? status, int page = 0}) async => PageResult.fromJson(
      await _api.get('/api/notices/all', {'status': status, 'page': page, 'size': AppConfig.pageSize}),
      Notice.fromJson);

  Future<Notice> get(String id) async => Notice.fromJson(await _api.get('/api/notices/$id'));

  Future<Notice> save(String? id, Json body) async =>
      Notice.fromJson(id == null ? await _api.post('/api/notices', body) : await _api.put('/api/notices/$id', body));

  Future<void> publish(String id) => _api.post('/api/notices/$id/publish');

  Future<void> pin(String id, bool pinned) => _api.patch('/api/notices/$id/pin', {'pinned': pinned});

  Future<void> archive(String id) => _api.post('/api/notices/$id/archive');
}
