import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

/// Uses the authenticated Laravel APIs. Researcher matching is done server-side
/// against the student's saved academic profile, never against guessed fields.
class MatchedUniversityRepository {
  const MatchedUniversityRepository(this.api);
  final ApiClient api;

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const ApiException('Unexpected API response.');
  }

  Future<Map<String, dynamic>> university(String openAlexOrLocalId) async {
    final id = openAlexOrLocalId.split('/').last;
    final response = _map(await api.get('/universities/$id'));
    return _map(response['university']);
  }

  Future<Map<String, dynamic>> researchers(int localId, {int page = 1}) async {
    return _map(await api
        .get('/universities/$localId/researchers?page=$page&per_page=20'));
  }

  Future<Map<String, dynamic>> researcher(String id,
      {required int universityId}) async {
    final shortId = id.split('/').last;
    final suffix = universityId > 0 ? '?university_id=$universityId' : '';
    final response = _map(await api.get('/researchers/$shortId$suffix'));
    return _map(response['researcher']);
  }
}
