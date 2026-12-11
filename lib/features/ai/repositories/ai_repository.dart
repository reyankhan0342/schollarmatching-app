import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/ai_models.dart';

class AiRepository {
  const AiRepository(this.api);
  final ApiClient api;

  Future<MatchReadiness> readiness() async {
    final data = await api.get('/ai/readiness');
    if (data is! Map) throw const ApiException('Invalid profile completion response.');
    return MatchReadiness.fromJson(data);
  }

  Future<bool> setConsent(bool allowed) async {
    final data = await api.send('POST', '/ai/consent', data: {'consent': allowed});
    return data is Map && data['ai_consent'] == true;
  }

  /// Research-based Top 20 from the Laravel matching service.
  Future<AiMatchPage> topMatches() async {
    final data = await api.send('GET', '/ai/top-matches',
      receiveTimeout: const Duration(seconds: 130));
    return AiMatchPage.fromJson(data, requestedPage: 1);
  }

  /// Server pagination: never download all 1,916 records to the phone.
  Future<AiMatchPage> allMatches({int page = 1}) async {
    if (page < 1) throw ArgumentError.value(page, 'page');
    final data = await api.send('GET', '/ai/all-matches?page=$page',
      receiveTimeout: const Duration(seconds: 130));
    return AiMatchPage.fromJson(data, requestedPage: page);
  }

  /// Compatibility for any older caller that expects a list.
  Future<List<AiUniversity>> matches() async => (await topMatches()).universities;

  Future<AiEmailDraft> emailDraft({
    required AiResearcher researcher,
    required AiUniversity university,
  }) async {
    final data = await api.send('POST', '/ai/email-draft', data: {
      'consent': true,
      'professor_name': researcher.name,
      'researcher_id': researcher.id,
      'university_name': university.name,
      'university_id': university.id,
    }, receiveTimeout: const Duration(seconds: 130));
    if (data is! Map) throw const ApiException('Invalid AI email draft response.');
    return AiEmailDraft.fromJson(data);
  }
}
