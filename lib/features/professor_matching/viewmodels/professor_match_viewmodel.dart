import 'package:flutter/foundation.dart';
import '../models/professor_match_models.dart';
import '../repositories/professor_match_repository.dart';

class ProfessorMatchViewModel extends ChangeNotifier {
  ProfessorMatchViewModel(this.repository);
  final ProfessorMatchRepository repository;
  List<MatchingUniversity> universities = [];
  List<MatchingProposal> proposals = [];
  MatchingUniversity? selectedUniversity;
  MatchingProposal? selectedProposal;
  ProfessorMatchResult? result;
  String? error;
  bool loading = false;
  bool searching = false;
  bool _disposed = false;

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    if (loading) return;
    loading = true;
    error = null;
    _emit();
    try {
      final loaded = await Future.wait<Object>([
        repository.universities(),
        repository.proposals(),
      ]);
      if (_disposed) return;
      universities = loaded[0] as List<MatchingUniversity>;
      proposals = loaded[1] as List<MatchingProposal>;
      final ready = proposals.where((p) => p.ready).toList();
      selectedProposal = ready.isNotEmpty ? ready.first : null;
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      _emit();
    }
  }

  void selectUniversity(MatchingUniversity university) {
    if (searching) return;
    selectedUniversity = university;
    result = null;
    error = null;
    _emit();
  }

  void selectProposal(MatchingProposal proposal) {
    if (searching || !proposal.ready) return;
    selectedProposal = proposal;
    result = null;
    error = null;
    _emit();
  }

  Future<void> findProfessors() async {
    if (searching || selectedUniversity == null || selectedProposal == null)
      return;
    searching = true;
    error = null;
    result = null;
    _emit();
    try {
      final matches = await repository.discover(
        universityId: selectedUniversity!.id,
        proposalId: selectedProposal!.id,
      );
      if (!_disposed) result = matches;
    } catch (e) {
      if (!_disposed) error = e.toString();
    } finally {
      searching = false;
      _emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
