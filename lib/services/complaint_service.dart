import '../config/app_config.dart';
import '../models/community.dart';
import '../models/json.dart';
import '../models/page_result.dart';
import 'api_client.dart';

class ComplaintService {
  ComplaintService(this._api);
  final ApiClient _api;

  Future<PageResult<Complaint>> mine({int page = 0}) async => PageResult.fromJson(
      await _api.get('/api/complaints/mine', {'page': page, 'size': AppConfig.pageSize}), Complaint.fromJson);

  Future<PageResult<Complaint>> all({String? status, int page = 0, int size = AppConfig.pageSize}) async =>
      PageResult.fromJson(
          await _api.get('/api/complaints', {'status': status, 'page': page, 'size': size}), Complaint.fromJson);

  Future<Complaint> get(String id) async => Complaint.fromJson(await _api.get('/api/complaints/$id'));

  Future<void> submit(Json body) => _api.post('/api/complaints', body);

  Future<void> assign(String id, String memberId) => _api.patch('/api/complaints/$id/assign', {'memberId': memberId});

  Future<void> changeStatus(String id, String status, String? note) =>
      _api.patch('/api/complaints/$id/status', {'status': status, 'resolutionNote': note});
}
