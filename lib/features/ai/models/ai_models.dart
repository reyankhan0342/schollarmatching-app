class SetupStep {
  const SetupStep({required this.id, required this.title, required this.complete});
  final String id, title;
  final bool complete;
  factory SetupStep.fromJson(Map value) => SetupStep(
    id: value['id']?.toString() ?? '',
    title: value['title']?.toString() ?? '',
    complete: value['complete'] == true,
  );
}

class MatchReadiness {
  const MatchReadiness({required this.complete, required this.aiConsent,
    required this.aiConfigured, required this.steps});
  final bool complete, aiConsent, aiConfigured;
  final List<SetupStep> steps;
  factory MatchReadiness.fromJson(Map data) => MatchReadiness(
    complete: data['complete'] == true,
    aiConsent: data['ai_consent'] == true,
    aiConfigured: data['ai_configured'] == true,
    steps: (data['steps'] as List? ?? const [])
      .whereType<Map>().map(SetupStep.fromJson).toList(),
  );
}

class AiResearcher {
  const AiResearcher({required this.id, required this.name,
    required this.score, required this.reason, required this.papers});
  final String id, name, reason;
  final int score;
  final List<String> papers;
  factory AiResearcher.fromJson(Map data) => AiResearcher(
    id: data['id']?.toString() ?? '', name: data['name']?.toString() ?? '',
    score: (data['score'] as num?)?.toInt() ?? 0,
    reason: data['reason']?.toString() ?? '',
    papers: (data['papers'] as List? ?? const []).map((v)=>v.toString()).toList(),
  );
}

class AiMatchedTopic {
  const AiMatchedTopic({required this.name, required this.subfield,
    required this.count, required this.relevance});
  final String name, subfield, relevance;
  final int count;

  factory AiMatchedTopic.fromJson(Map data) => AiMatchedTopic(
    name: data['name']?.toString() ?? '',
    subfield: data['subfield']?.toString() ?? '',
    count: _aiInt(data['count']),
    relevance: data['relevance']?.toString() ?? '',
  );
}

int _aiInt(dynamic value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

class AiUniversity {
  const AiUniversity({required this.id, required this.name,
    required this.score, required this.reason, required this.researchers,
    required this.evidence, this.city = '', this.matchLevel = '',
    this.directResearchCount = 0, this.relatedResearchCount = 0,
    this.csResearchCount = 0, this.programVerified = false,
    this.supervisorVerified = false, this.matchedTopics = const []});

  final String id, name, reason, city, matchLevel;
  /// Ranking points from the server, NOT an admission percentage.
  final int score, directResearchCount, relatedResearchCount, csResearchCount;
  final bool programVerified, supervisorVerified;
  final List<AiResearcher> researchers;
  final List<String> evidence;
  final List<AiMatchedTopic> matchedTopics;

  factory AiUniversity.fromJson(Map data) => AiUniversity(
    id: data['id']?.toString() ?? '',
    name: data['name']?.toString() ?? '',
    score: _aiInt(data['score']),
    reason: data['reason']?.toString() ?? '',
    city: data['city']?.toString() ?? '',
    matchLevel: data['match_level']?.toString() ?? '',
    directResearchCount: _aiInt(data['direct_research_count']),
    relatedResearchCount: _aiInt(data['related_research_count']),
    csResearchCount: _aiInt(data['cs_research_count']),
    programVerified: data['program_verified'] == true,
    supervisorVerified: data['supervisor_verified'] == true,
    researchers: (data['researchers'] as List? ?? const [])
        .whereType<Map>().map(AiResearcher.fromJson).toList(),
    evidence: (data['evidence_works'] as List? ?? const [])
        .whereType<Map>().map((e) => e['title']?.toString() ?? '')
        .where((e) => e.isNotEmpty).toList(),
    matchedTopics: (data['matched_topics'] as List? ?? const [])
        .whereType<Map>().map(AiMatchedTopic.fromJson)
        .where((topic) => topic.name.isNotEmpty).toList(),
  );
}

class AiMatchPage {
  const AiMatchPage({required this.universities, required this.total,
    required this.page, required this.lastPage});
  final List<AiUniversity> universities;
  final int total, page, lastPage;

  factory AiMatchPage.fromJson(dynamic response, {required int requestedPage}) {
    // ApiClient may already unwrap `data`, or the endpoint may return
    // Laravel's `{success, data: {...}}` / paginator envelope.
    dynamic current = response;
    for (var i = 0; i < 4; i++) {
      if (current is! Map || current['universities'] is List ||
          current['results'] is List || current['items'] is List ||
          current['data'] is List) break;
      if (current['data'] is Map) {
        current = current['data'];
      } else {
        break;
      }
    }
    if (current is! Map) {
      throw const FormatException('Unexpected university matches response.');
    }
    final pagination = current['pagination'] is Map
        ? current['pagination'] as Map : const {};
    final meta = current['meta'] is Map ? current['meta'] as Map : const {};
    final raw = current['universities'] ?? current['results'] ??
        current['items'] ?? current['data'];
    if (raw is! List) {
      throw const FormatException('University matches list is missing.');
    }
    final items = raw.whereType<Map>().map(AiUniversity.fromJson)
        .where((item) => item.id.isNotEmpty && item.name.isNotEmpty).toList();
    final page = _aiInt(current['current_page'] ?? current['page'] ??
        pagination['current_page'] ?? pagination['page'] ??
        meta['current_page'], requestedPage);
    final total = _aiInt(current['total_matches'] ?? current['total'] ??
        pagination['total_matches'] ?? pagination['total'] ??
        meta['total'], items.length);
    final pageSize = _aiInt(current['per_page'] ?? pagination['per_page'] ??
        meta['per_page'], 20);
    final last = _aiInt(current['last_page'] ?? pagination['last_page'] ??
        meta['last_page'], pageSize > 0 ? (total / pageSize).ceil() : 1);
    return AiMatchPage(
      universities: items, total: total, page: page,
      lastPage: last < 1 ? 1 : last,
    );
  }
}

class AiEmailDraft {
  const AiEmailDraft({required this.subject, required this.body,
      required this.from, required this.gmailConnected});
  final String subject, body, from;
  final bool gmailConnected;
  factory AiEmailDraft.fromJson(Map data) => AiEmailDraft(
    subject: data['subject']?.toString() ?? '',
    body: data['draft']?.toString() ?? '',
    from: data['from']?.toString() ?? '',
    gmailConnected: data['gmail_connected'] == true,
  );
}
