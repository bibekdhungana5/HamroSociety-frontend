import 'json.dart';

class PageResult<T> {
  final List<T> items;
  final int page;
  final int totalItems;
  final int totalPages;

  const PageResult({required this.items, required this.page, required this.totalItems, required this.totalPages});

  bool get hasMore => page + 1 < totalPages;

  factory PageResult.fromJson(Json json, T Function(Json) fromJson) => PageResult(
        items: toList(json['items'], fromJson),
        page: json['page'] as int,
        totalItems: json['totalItems'] as int,
        totalPages: json['totalPages'] as int,
      );
}
