import '../models/json.dart';
import '../models/money.dart';
import '../models/page_result.dart';
import 'api_client.dart';
import 'paging.dart';

class PaymentService {
  PaymentService(this._api);
  final ApiClient _api;

  Future<List<Payment>> myPayments() => _all('/api/payments/mine');

  Future<List<Payment>> ofHousehold(String householdId) => _all('/api/payments', householdId);

  Future<Payment> record(Json body) async => Payment.fromJson(await _api.post('/api/payments', body));

  Future<List<Payment>> _all(String path, [String? householdId]) => fetchAll((page, size) async => PageResult.fromJson(
      await _api.get(path, {'householdId': householdId, 'page': page, 'size': size}), Payment.fromJson));
}
