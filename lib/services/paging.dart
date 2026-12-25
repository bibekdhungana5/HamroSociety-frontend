import '../models/page_result.dart';

/// Loads every page. Used for totals and for dropdowns, which need the full list.
Future<List<T>> fetchAll<T>(Future<PageResult<T>> Function(int page, int size) fetch) async {
  final all = <T>[];
  var page = 0;
  while (true) {
    final result = await fetch(page++, 100);
    all.addAll(result.items);
    if (!result.hasMore) return all;
  }
}
