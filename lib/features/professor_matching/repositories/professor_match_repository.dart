import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../profile/models/profile_schemas.dart';
import '../../profile/repositories/profile_repository.dart';
import '../models/professor_match_models.dart';

/// Uses authenticated Laravel data only. OpenAlex institution IDs are not compatible
/// with Laravel's /universities/{id}/matching-professors endpoint.
class ProfessorMatchRepository {
  const ProfessorMatchRepository(this.api);
  final ApiClient api;

  Future<List<MatchingUniversity>> universities() async {
    final collected = <MatchingUniversity>[];
    final ids = <int>{};
    for (var page = 1; page <= 10; page++) {
      final response = await api.get('/universities?per_page=100&page=$page');
      dynamic value = response;
      if (value is Map && value['universities'] != null)
        value = value['universities'];
      final rows = value is List
          ? value
          : value is Map
              ? (value['data'] ?? value['items'] ?? value['results'])
              : null;
      if (rows is! List) {
        throw const ApiException(
            'University list response is not supported. Confirm GET /api/v1/universities.');
      }
      for (final row in rows.whereType<Map>()) {
        final university = MatchingUniversity.fromJson(row);
        if (university.id > 0 &&
            university.name.isNotEmpty &&
            ids.add(university.id)) {
          collected.add(university);
        }
      }
      // Handle Laravel pagination and non-paginated arrays.
      final paging = value is Map ? value : const {};
      final last = int.tryParse('${paging['last_page'] ?? 0}') ?? 0;
      final next = paging['next_page_url'];
      if (last > 0 && page >= last) break;
      if (last == 0 && (value is List || next == null)) break;
      if (rows.isEmpty) break;
    }
    collected
        .sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return collected;
  }

  Future<List<MatchingProposal>> proposals() async {
    final items = await ProfileRepository(api).list(ProfileSchemas.proposals);
    return items
        .map((item) => MatchingProposal.fromJson(item.data))
        .where((item) => item.id > 0 && item.title.isNotEmpty)
        .toList();
  }

  Future<ProfessorMatchResult> discover({
    required int universityId,
    required int proposalId,
  }) async {
    if (universityId <= 0 || proposalId <= 0) {
      throw ArgumentError('A university and a research proposal are required.');
    }
    final response = await api.send(
      'POST',
      '/universities/$universityId/matching-professors',
      data: {'proposal_id': proposalId},
      receiveTimeout: const Duration(seconds: 240),
    );
    if (response is! Map) {
      throw const ApiException('Invalid professor matching API response.');
    }
    return ProfessorMatchResult.fromJson(response);
  }
}
