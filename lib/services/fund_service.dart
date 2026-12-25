import '../config/app_config.dart';
import '../config/format.dart';
import '../models/json.dart';
import '../models/money.dart';
import '../models/page_result.dart';
import 'api_client.dart';

/// Funds, income and expenses.
class FundService {
  FundService(this._api);
  final ApiClient _api;

  Future<List<Fund>> funds() async => toList(await _api.get('/api/funds'), Fund.fromJson);

  Future<FundSummary> summary({DateTime? from, DateTime? to}) async => FundSummary.fromJson(await _api.get(
      '/api/funds/summary', {'from': from == null ? null : isoDay(from), 'to': to == null ? null : isoDay(to)}));

  Future<void> create(String name, String? description) =>
      _api.post('/api/funds', {'name': name, 'description': description});

  Future<void> update(String id, String name, String? description, bool active) =>
      _api.put('/api/funds/$id', {'name': name, 'description': description, 'active': active});

  Future<PageResult<MoneyTransaction>> transactions({String? type, String? status, int page = 0}) async =>
      PageResult.fromJson(
          await _api
              .get('/api/transactions', {'type': type, 'status': status, 'page': page, 'size': AppConfig.pageSize}),
          MoneyTransaction.fromJson);

  Future<void> recordExpense(Json body) => _api.post('/api/transactions/expenses', body);

  Future<void> approve(String id) => _api.post('/api/transactions/$id/approve');

  Future<void> reject(String id) => _api.post('/api/transactions/$id/reject');
}
