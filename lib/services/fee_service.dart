import '../config/app_config.dart';
import '../config/format.dart';
import '../models/json.dart';
import '../models/money.dart';
import '../models/page_result.dart';
import 'api_client.dart';
import 'paging.dart';

/// Fee types and invoices.
class FeeService {
  FeeService(this._api);
  final ApiClient _api;

  Future<List<FeeType>> feeTypes() async => toList(await _api.get('/api/fee-types'), FeeType.fromJson);

  Future<void> saveFeeType(String? id, Json body) =>
      id == null ? _api.post('/api/fee-types', body) : _api.put('/api/fee-types/$id', body);

  Future<PageResult<Invoice>> invoices(
          {String? status, String? householdId, int page = 0, int size = AppConfig.pageSize}) async =>
      PageResult.fromJson(
          await _api
              .get('/api/invoices', {'status': status, 'householdId': householdId, 'page': page, 'size': size}),
          Invoice.fromJson);

  Future<List<Invoice>> myInvoices() => fetchAll((page, size) async =>
      PageResult.fromJson(await _api.get('/api/invoices/mine', {'page': page, 'size': size}), Invoice.fromJson));

  Future<List<Invoice>> openInvoicesOf(String householdId) async =>
      (await fetchAll((page, size) => invoices(householdId: householdId, page: page, size: size)))
          .where((invoice) => invoice.isOpen)
          .toList();

  Future<Invoice> invoice(String id) async => Invoice.fromJson(await _api.get('/api/invoices/$id'));

  /// Creates one invoice for every active household. Returns (created, skipped).
  Future<(int, int)> createInvoices(String feeTypeId, DateTime periodStart, DateTime dueDate) async {
    final data = await _api.post('/api/invoices',
        {'feeTypeId': feeTypeId, 'periodStart': isoDay(periodStart), 'dueDate': isoDay(dueDate)});
    return (data['created'] as int, data['skipped'] as int);
  }
}
