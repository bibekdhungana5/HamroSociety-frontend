import '../config/app_config.dart';
import '../models/community.dart';
import '../models/json.dart';
import '../models/page_result.dart';
import 'api_client.dart';

class ProposalService {
  ProposalService(this._api);
  final ApiClient _api;

  Future<PageResult<Proposal>> list({String? status, int page = 0}) async => PageResult.fromJson(
      await _api.get('/api/proposals', {'status': status, 'page': page, 'size': AppConfig.pageSize}),
      Proposal.fromJson);

  Future<ProposalDetail> get(String id) async => ProposalDetail.fromJson(await _api.get('/api/proposals/$id'));

  Future<void> save(String? id, Json body) =>
      id == null ? _api.post('/api/proposals', body) : _api.put('/api/proposals/$id', body);

  /// Voting starts now when [startsAt] is empty.
  Future<void> openVoting(String id, DateTime? startsAt, DateTime endsAt) => _api.post('/api/proposals/$id/open-voting',
      {'startsAt': startsAt?.toIso8601String(), 'endsAt': endsAt.toIso8601String()});

  Future<void> vote(String id, String choice) => _api.post('/api/proposals/$id/votes', {'choice': choice});
}
