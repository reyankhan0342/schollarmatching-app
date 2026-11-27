import 'package:flutter/foundation.dart';
import '../models/university.dart';
import '../repositories/university_repository.dart';

/// China-only university search with safe pagination and stale-request guards.
class UniversityViewModel extends ChangeNotifier {
  UniversityViewModel(this.repository);

  final UniversityRepository repository;
  List<University> items = [];
  bool loading = false;
  bool loadingMore = false;
  String? error;
  int page = 0;
  int total = 0;
  int _request = 0;
  String query = '';

  bool get hasMore =>
      items.length < total && page > 0 && !loading && !loadingMore;

  Future<void> search(String value) async {
    final request = ++_request;
    query = value.trim();
    loading = true;
    loadingMore = false;
    error = null;
    items = [];
    page = 0;
    total = 0;
    notifyListeners();
    try {
      final result = await repository.searchPage(query);
      if (request != _request) return;
      items = result.items;
      page = result.page;
      total = result.total;
    } catch (e) {
      if (request == _request) error = e.toString();
    } finally {
      if (request == _request) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() async {
    if (!hasMore) return;
    final request = _request;
    loadingMore = true;
    notifyListeners();
    try {
      final next = await repository.searchPage(query, page: page + 1);
      if (request != _request) return;
      final seen = items.map((u) => u.id).toSet();
      items = [...items, ...next.items.where((u) => seen.add(u.id))];
      page = next.page;
      total = next.total;
    } catch (e) {
      if (request == _request) error = e.toString();
    } finally {
      if (request == _request) {
        loadingMore = false;
        notifyListeners();
      }
    }
  }
}
