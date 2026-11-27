/// OpenAlex institution data. Only verified fields are displayed.
/// Public discovery is restricted to institutions in China (country code CN).
class University {
  const University({
    required this.id,
    required this.name,
    required this.country,
    required this.city,
    this.website,
    this.type = '',
    this.worksCount = 0,
    this.citedByCount = 0,
    this.description = '',
    this.topics = const [],
    this.region = '',
    this.ror,
    this.wikipedia,
    this.wikidata,
    this.latitude,
    this.longitude,
    this.hIndex,
    this.countsByYear = const [],
  });

  final String id, name, country, city, type, description, region;
  final String? website, ror, wikipedia, wikidata;
  final double? latitude, longitude;
  final int? hIndex;
  final int worksCount, citedByCount;
  final List<String> topics;
  final List<UniversityYearCount> countsByYear;

  String get shortId => id.split('/').last;

  factory University.fromJson(Map<String, dynamic> json) {
    final geo = json['geo'] is Map ? json['geo'] as Map : const {};
    final ids = json['ids'] is Map ? json['ids'] as Map : const {};
    final stats = json['summary_stats'] is Map ? json['summary_stats'] as Map : const {};
    final rows = json['counts_by_year'] is List ? json['counts_by_year'] as List : const [];
    final topics = json['topics'] is List ? json['topics'] as List : const [];

    String? optional(dynamic value) {
      final text = value?.toString().trim();
      return text == null || text.isEmpty ? null : text;
    }

    return University(
      id: json['id']?.toString() ?? '',
      name: json['display_name']?.toString() ?? 'Unknown institution',
      country: json['country_code']?.toString() ?? '',
      city: geo['city']?.toString() ?? '',
      region: geo['region']?.toString() ?? '',
      website: optional(json['homepage_url']),
      ror: optional(ids['ror']),
      wikipedia: optional(ids['wikipedia']),
      wikidata: optional(ids['wikidata']),
      latitude: (geo['latitude'] as num?)?.toDouble(),
      longitude: (geo['longitude'] as num?)?.toDouble(),
      type: json['type']?.toString() ?? '',
      worksCount: (json['works_count'] as num?)?.toInt() ?? 0,
      citedByCount: (json['cited_by_count'] as num?)?.toInt() ?? 0,
      hIndex: (stats['h_index'] as num?)?.toInt(),
      topics: topics.whereType<Map>()
          .map((t) => t['display_name']?.toString() ?? '')
          .where((text) => text.isNotEmpty)
          .take(12).toList(),
      countsByYear: rows.whereType<Map>()
          .map((row) => UniversityYearCount.fromJson(row))
          .where((row) => row.year > 0)
          .toList()..sort((a, b) => a.year.compareTo(b.year)),
    );
  }
}

class UniversityYearCount {
  const UniversityYearCount({
    required this.year,
    required this.works,
    required this.citations,
  });

  final int year, works, citations;

  factory UniversityYearCount.fromJson(Map raw) => UniversityYearCount(
        year: (raw['year'] as num?)?.toInt() ?? 0,
        works: (raw['works_count'] as num?)?.toInt() ?? 0,
        citations: (raw['cited_by_count'] as num?)?.toInt() ?? 0,
      );
}
