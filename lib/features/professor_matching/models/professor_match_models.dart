class MatchingUniversity {
  const MatchingUniversity(
      {required this.id, required this.name, this.country = 'China'});
  final int id;
  final String name;
  final String country;

  factory MatchingUniversity.fromJson(Map<dynamic, dynamic> json) {
    final id = int.tryParse('${json['id'] ?? ''}') ?? 0;
    return MatchingUniversity(
      id: id,
      name: '${json['name'] ?? json['display_name'] ?? ''}'.trim(),
      country: '${json['country'] ?? 'China'}',
    );
  }
}

class MatchingProposal {
  const MatchingProposal(
      {required this.id, required this.title, required this.status});
  final int id;
  final String title;
  final String status;
  bool get ready => status.toLowerCase() == 'ready';

  factory MatchingProposal.fromJson(Map<dynamic, dynamic> json) =>
      MatchingProposal(
        id: int.tryParse('${json['id'] ?? ''}') ?? 0,
        title: '${json['title'] ?? ''}'.trim(),
        status: '${json['status'] ?? ''}'.trim(),
      );
}

class MatchingProfessor {
  const MatchingProfessor({
    required this.name,
    required this.title,
    required this.department,
    required this.researchAreas,
    required this.matchScore,
    required this.matchReason,
    required this.officialProfileUrl,
    required this.verificationNote,
    required this.sources,
  });
  final String name,
      title,
      department,
      matchReason,
      officialProfileUrl,
      verificationNote;
  final List<String> researchAreas, sources;
  final int matchScore;

  factory MatchingProfessor.fromJson(Map<dynamic, dynamic> json) {
    List<String> strings(dynamic input) => input is List
        ? input.whereType<String>().where((x) => x.trim().isNotEmpty).toList()
        : <String>[];
    return MatchingProfessor(
      name: '${json['name'] ?? ''}',
      title: '${json['title'] ?? ''}',
      department: '${json['department'] ?? ''}',
      researchAreas: strings(json['research_areas']),
      matchScore: (num.tryParse('${json['match_score'] ?? 0}') ?? 0).round(),
      matchReason: '${json['match_reason'] ?? ''}',
      officialProfileUrl: '${json['official_profile_url'] ?? ''}',
      verificationNote: '${json['verification_note'] ?? ''}',
      sources: strings(json['sources']),
    );
  }
}

class ProfessorMatchResult {
  const ProfessorMatchResult({
    required this.professors,
    required this.coverageNote,
    required this.matchingBasis,
    required this.provider,
  });
  final List<MatchingProfessor> professors;
  final String coverageNote, matchingBasis, provider;

  factory ProfessorMatchResult.fromJson(Map<dynamic, dynamic> json) {
    final raw = json['professors'];
    if (raw is! List)
      throw const FormatException('Missing professors list in API response.');
    return ProfessorMatchResult(
      professors: raw.whereType<Map>().map(MatchingProfessor.fromJson).toList(),
      coverageNote: '${json['coverage_note'] ?? ''}',
      matchingBasis: '${json['matching_basis'] ?? ''}',
      provider: '${json['provider'] ?? ''}',
    );
  }
}
