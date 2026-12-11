import 'package:flutter/foundation.dart';

import '../models/ai_models.dart';
import '../repositories/ai_repository.dart';

class AiMatchesViewModel extends ChangeNotifier {
  AiMatchesViewModel(this.repository);
  final AiRepository repository;

  MatchReadiness? readiness;
  List<AiUniversity> topUniversities = [];
  List<AiUniversity> universities = [];
  String? error;
  String? allError;
  bool loading = false;
  bool loadingAll = false;
  int totalMatches = 0;
  int currentPage = 0;
  int lastPage = 1;
  int _generation = 0;
  bool _disposed = false;
  bool _allRequested = false;

  bool get hasMatches => topUniversities.isNotEmpty || universities.isNotEmpty;
  bool get hasMore => currentPage < lastPage;
  bool get canMatch => readiness?.complete == true &&
      readiness?.aiConsent == true;

  void _notify() { if (!_disposed) notifyListeners(); }

  /// Refresh the Home preview using Top Matches API only.
  Future<void> load({bool refreshReadiness = true}) async {
    final request = ++_generation;
    loading = true;
    error = null;
    _notify();
    try {
      if (refreshReadiness || readiness == null) {
        final status = await repository.readiness();
        if (request != _generation || _disposed) return;
        readiness = status;
      }
      if (!canMatch) {
        topUniversities = [];
        universities = [];
        totalMatches = 0;
        currentPage = 0;
        lastPage = 1;
        return;
      }
      final top = await repository.topMatches();
      if (request != _generation || _disposed) return;
      topUniversities = top.universities;
      totalMatches = top.total;
      // Invalidate the All Matches page after a profile refresh.
      universities = [];
      currentPage = 0;
      lastPage = top.lastPage;
    } catch (e) {
      if (request == _generation && !_disposed) error = e.toString();
    } finally {
      if (request == _generation && !_disposed) {
        loading = false;
        _notify();
        if (_allRequested && canMatch && currentPage == 0) {
          await loadMore();
        }
      }
    }
  }

  /// Called when the Matches tab is selected; loads page 1 once.
  Future<void> openAll() async {
    _allRequested = true;
    if (!canMatch || loadingAll || currentPage > 0) return;
    await loadMore();
  }

  Future<void> refreshAll() async {
    _allRequested = true;
    if (loadingAll) return;
    universities = [];
    currentPage = 0;
    lastPage = 1;
    await loadMore();
  }

  Future<void> loadMore() async {
    if (!canMatch || loadingAll || (currentPage > 0 && !hasMore)) return;
    final request = _generation;
    final nextPage = currentPage + 1;
    loadingAll = true;
    allError = null;
    _notify();
    try {
      final result = await repository.allMatches(page: nextPage);
      if (_disposed || request != _generation) return;
      // Prevent duplicates if the backend repeats an entry between pages.
      final seen = universities.map((u) => u.id).toSet();
      universities = [...universities,
        ...result.universities.where((u) => seen.add(u.id))];
      currentPage = result.page;
      lastPage = result.lastPage;
      totalMatches = result.total;
    } catch (e) {
      if (!_disposed && request == _generation) allError = e.toString();
    } finally {
      if (!_disposed && request == _generation) {
        loadingAll = false;
        _notify();
      }
    }
  }

  Future<void> allowAi() async {
    try {
      error = null;
      _notify();
      if (!await repository.setConsent(true)) {
        error = 'Matching permission could not be saved.';
        _notify();
        return;
      }
      await load();
    } catch (e) { error = e.toString(); _notify(); }
  }

  Future<void> disallowAi() async {
    ++_generation;
    loading = false;
    loadingAll = false;
    topUniversities = [];
    universities = [];
    totalMatches = 0;
    currentPage = 0;
    lastPage = 1;
    error = null;
    allError = null;
    _notify();
    try {
      await repository.setConsent(false);
      await load();
    } catch (e) { error = e.toString(); _notify(); }
  }

  @override
  void dispose() { _disposed = true; ++_generation; super.dispose(); }
}
