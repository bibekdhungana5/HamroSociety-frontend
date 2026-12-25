import 'package:flutter/foundation.dart';

import '../models/page_result.dart';
import '../services/api_client.dart';

/// Loading, error and data of one thing. Every screen uses this or [ListLoader].
class DataLoader<T> extends ChangeNotifier {
  DataLoader(this._fetch) {
    load();
  }

  final Future<T> Function() _fetch;
  T? data;
  String? error;
  bool loading = true;
  bool _closed = false;
  int _request = 0;

  Future<void> load() async {
    final request = ++_request;
    loading = true;
    error = null;
    _notify();
    try {
      final result = await _fetch();
      if (request != _request) return;
      data = result;
    } on ApiException catch (e) {
      if (request != _request) return;
      error = e.message;
    }
    loading = false;
    _notify();
  }

  void _notify() {
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}

/// A list that loads page by page.
class ListLoader<T> extends ChangeNotifier {
  ListLoader(this._fetch) {
    refresh();
  }

  final Future<PageResult<T>> Function(int page) _fetch;
  List<T> items = [];
  int totalItems = 0;
  String? error;
  bool loading = true;
  bool hasMore = false;
  int _page = 0;
  int _request = 0;
  bool _closed = false;

  /// [clear] removes the old rows at once, for example when a filter changes.
  Future<void> refresh({bool clear = false}) {
    if (clear) items = [];
    return _load(0);
  }

  Future<void> loadMore() async {
    if (!loading && hasMore && error == null) await _load(_page + 1);
  }

  Future<void> retry() => _load(items.isEmpty ? 0 : _page + 1);

  Future<void> _load(int page) async {
    final request = ++_request;
    loading = true;
    error = null;
    _notify();
    try {
      final result = await _fetch(page);
      if (request != _request) return; // a newer search has started
      items = page == 0 ? result.items : [...items, ...result.items];
      totalItems = result.totalItems;
      hasMore = result.hasMore;
      _page = page;
    } on ApiException catch (e) {
      if (request != _request) return;
      error = e.message;
    }
    loading = false;
    _notify();
  }

  void _notify() {
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
