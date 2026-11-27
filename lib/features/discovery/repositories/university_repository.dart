import 'package:dio/dio.dart';
import '../models/university.dart';

class UniversityPage {
  const UniversityPage(this.items, this.page, this.total);
  final List<University> items;
  final int page, total;
}

/// OpenAlex data layer. No website scraping or WebView.
class UniversityRepository {
  UniversityRepository()
      : _dio = Dio(BaseOptions(
          baseUrl: 'https://api.openalex.org',
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 25),
          headers: {'Accept': 'application/json'},
        ));

  final Dio _dio;

  Future<UniversityPage> searchPage(String term, {int page = 1}) async {
    final response = await _dio.get('/institutions', queryParameters: {
      'filter': 'country_code:CN,type:education',
      'per-page': 25,
      'page': page,
      'sort': 'works_count:desc',
      if (term.trim().isNotEmpty) 'search': term.trim(),
    });
    final data = response.data is Map ? response.data as Map : const {};
    final records =
        data['results'] is List ? data['results'] as List : const [];
    final meta = data['meta'] is Map ? data['meta'] as Map : const {};
    final universities = records
        .whereType<Map>()
        .map((row) => University.fromJson(Map<String, dynamic>.from(row)))
        .where(
            (item) => item.country.toUpperCase() == 'CN' && item.id.isNotEmpty)
        .toList();
    return UniversityPage(
      universities,
      page,
      (meta['count'] as num?)?.toInt() ?? universities.length,
    );
  }

  Future<List<University>> search(String term) async =>
      (await searchPage(term)).items;

  Future<University> detail(String id) async {
    final shortId = id.split('/').last;
    if (!RegExp(r'^I\d+$').hasMatch(shortId)) {
      throw ArgumentError('Invalid university ID.');
    }
    final response = await _dio.get('/institutions/$shortId');
    final university = University.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
    if (university.country.toUpperCase() != 'CN' ||
        university.type.toLowerCase() != 'education') {
      throw StateError('Only educational institutions in China are supported.');
    }
    return university;
  }

  void dispose() => _dio.close();
}
