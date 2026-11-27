import 'package:flutter/foundation.dart';
import '../models/university.dart';
import '../models/university_media.dart';
import '../repositories/university_repository.dart';
import '../repositories/university_media_repository.dart';

/// Detail state is independent of search and researcher directory state.
class UniversityDetailViewModel extends ChangeNotifier {
  UniversityDetailViewModel({
    required this.repository,
    required this.mediaRepository,
  });

  final UniversityRepository repository;
  final UniversityMediaRepository mediaRepository;
  University? university;
  UniversityMedia media = const UniversityMedia();
  bool loading = false;
  bool enriching = false;
  String? error;
  int _request = 0;
  bool _disposed = false;

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load(String id) async {
    final request = ++_request;
    loading = true;
    enriching = false;
    error = null;
    university = null;
    media = const UniversityMedia();
    _emit();
    try {
      final result = await repository.detail(id);
      if (request != _request || _disposed) return;
      university = result;
      loading = false;
      enriching = true;
      _emit();
      final additional = await mediaRepository.load(result);
      if (request != _request || _disposed) return;
      media = additional;
    } catch (e) {
      if (request != _request || _disposed) return;
      if (university == null) error = e.toString();
    } finally {
      if (request == _request && !_disposed) {
        loading = false;
        enriching = false;
        _emit();
      }
    }
  }

  @override
  void dispose() {
    _request++;
    _disposed = true;
    mediaRepository.dispose();
    super.dispose();
  }
}
