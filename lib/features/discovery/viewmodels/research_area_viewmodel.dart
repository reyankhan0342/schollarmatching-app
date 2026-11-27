import 'package:flutter/foundation.dart';
import '../models/professor.dart';
import '../models/research_area.dart';
import '../repositories/professor_repository.dart';
import '../repositories/research_area_repository.dart';

/// Progressive filtering over OpenAlex university-affiliated author pages.
/// The count reflects matches FOUND, not the total researchers in the area.
class ResearchAreaViewModel extends ChangeNotifier {
  ResearchAreaViewModel({
    required this.universityId,
    required this.area,
    ProfessorRepository? professorRepository,
    ResearchAreaRepository? areaRepository,
  })  : professors = professorRepository ?? ProfessorRepository(),
        areas = areaRepository ?? const ResearchAreaRepository();

  final String universityId;
  final ResearchArea area;
  final ProfessorRepository professors;
  final ResearchAreaRepository areas;

  final List<Professor> researchers = [];
  bool loading = false;
  String? error;
  int page = 0;
  int totalAuthors = 0;
  bool hasMore = true;
  bool _disposed = false;
  int _request = 0;

  Future<void> refresh() async {
    if (_disposed) return;
    _request++;
    // Cancel the previous request logically. Its completion is ignored via
    // _request, while this new refresh can start immediately.
    loading = false;
    researchers.clear();
    page = 0;
    totalAuthors = 0;
    hasMore = true;
    error = null;
    _notify();
    await loadMore();
  }

  Future<void> loadMore() async {
    if (loading || !hasMore || _disposed) return;
    final request = _request;
    loading = true;
    error = null;
    _notify();
    try {
      final next = await areas.universityAuthors(
        professors, universityId, page: page + 1,
      );
      if (_disposed || request != _request) return;
      final ids = researchers.map((p) => p.id).toSet();
      researchers.addAll(next.items.where((person) =>
          areas.belongsToArea(person, area) && ids.add(person.id)));
      page = next.page;
      totalAuthors = next.total;
      hasMore = next.items.isNotEmpty && page * 25 < totalAuthors;
    } catch (e) {
      if (!_disposed && request == _request) error = e.toString();
    } finally {
      if (!_disposed && request == _request) {
        loading = false;
        _notify();
      }
    }
  }

  void _notify() { if (!_disposed) notifyListeners(); }

  @override
  void dispose() {
    _disposed = true;
    professors.dispose();
    super.dispose();
  }
}
