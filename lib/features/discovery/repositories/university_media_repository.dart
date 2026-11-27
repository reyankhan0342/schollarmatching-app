import 'package:dio/dio.dart';

import '../models/university.dart';
import '../models/university_media.dart';

/// Enriches OpenAlex records with real Wikipedia descriptions and Wikimedia media.
/// Missing pages or network errors result in an empty enrichment rather than fake facts.
class UniversityMediaRepository {
  UniversityMediaRepository()
      : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 20),
          headers: {
            'Accept': 'application/json',
            'User-Agent': 'ScholarMatchMobile/1.0 (university discovery)',
          },
        ));

  final Dio _dio;

  Future<UniversityMedia> load(University university) async {
    final wiki = Uri.tryParse(university.wikipedia ?? '');
    final qid = university.wikidata?.split('/').last;
    String summary = '';
    String shortDescription = '';
    String? hero;
    String? articleUrl;
    int? founded;
    List<UniversityImage> gallery = const [];

    // Use only OpenAlex-linked Wikipedia pages, not guessed title matches.
    if (wiki != null && wiki.host == 'en.wikipedia.org' &&
        wiki.path.startsWith('/wiki/')) {
      final title = wiki.pathSegments.skip(1).join('/');
      if (title.isNotEmpty) {
        try {
          final response = await _dio.get(
            'https://en.wikipedia.org/api/rest_v1/page/summary/$title',
          );
          final page = response.data is Map ? response.data as Map : const {};
          summary = page['extract']?.toString() ?? '';
          shortDescription = page['description']?.toString() ?? '';
          final original = page['originalimage'];
          final thumbnail = page['thumbnail'];
          hero = original is Map ? original['source']?.toString() : null;
          hero ??= thumbnail is Map ? thumbnail['source']?.toString() : null;
          articleUrl = wiki.toString();
        } catch (_) {
          // A missing Wikipedia article must not block an OpenAlex profile.
        }
      }
    }

    if (qid != null && RegExp(r'^Q\d+$').hasMatch(qid)) {
      try {
        final response = await _dio.get(
          'https://www.wikidata.org/w/api.php',
          queryParameters: {
            'action': 'wbgetentities',
            'format': 'json',
            'ids': qid,
            'props': 'claims',
          },
        );
        final data = response.data is Map ? response.data as Map : const {};
        final entities = data['entities'] is Map ? data['entities'] as Map : const {};
        final entity = entities[qid] is Map ? entities[qid] as Map : const {};
        final claims = entity['claims'] is Map ? entity['claims'] as Map : const {};
        founded = _foundedYear(claims['P571']);
        final commonsCategory = _statementString(claims['P373']);
        if (commonsCategory != null && commonsCategory.isNotEmpty) {
          gallery = await _commonsGallery(commonsCategory);
        }
      } catch (_) {
        // Wikimedia enrichment is optional and never blocks researcher discovery.
      }
    }

    return UniversityMedia(
      summary: summary,
      shortDescription: shortDescription,
      heroImage: hero,
      sourceUrl: articleUrl,
      foundedYear: founded,
      gallery: gallery,
    );
  }

  String? _statementString(dynamic statements) {
    if (statements is! List || statements.isEmpty) return null;
    for (final statement in statements) {
      if (statement is! Map) continue;
      final snak = statement['mainsnak'];
      if (snak is! Map) continue;
      final datavalue = snak['datavalue'];
      if (datavalue is! Map) continue;
      final value = datavalue['value'];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  int? _foundedYear(dynamic statements) {
    if (statements is! List || statements.isEmpty) return null;
    for (final statement in statements) {
      if (statement is! Map) continue;
      final snak = statement['mainsnak'];
      final data = snak is Map ? snak['datavalue'] : null;
      final value = data is Map ? data['value'] : null;
      final time = value is Map ? value['time']?.toString() : null;
      if (time == null) continue;
      final match = RegExp(r'^[+-](\d{4})-').firstMatch(time);
      if (match != null) return int.tryParse(match.group(1)!);
    }
    return null;
  }

  Future<List<UniversityImage>> _commonsGallery(String category) async {
    final response = await _dio.get(
      'https://commons.wikimedia.org/w/api.php',
      queryParameters: {
        'action': 'query',
        'format': 'json',
        'generator': 'categorymembers',
        'gcmtitle': 'Category:$category',
        'gcmtype': 'file',
        'gcmlimit': 20,
        'prop': 'imageinfo',
        'iiprop': 'url|extmetadata|mime',
        'iiurlwidth': 1000,
      },
    );
    final root = response.data is Map ? response.data as Map : const {};
    final query = root['query'] is Map ? root['query'] as Map : const {};
    final pages = query['pages'] is Map ? query['pages'] as Map : const {};
    final images = <UniversityImage>[];
    for (final page in pages.values) {
      if (page is! Map || page['imageinfo'] is! List) continue;
      final infoRows = page['imageinfo'] as List;
      if (infoRows.isEmpty || infoRows.first is! Map) continue;
      final info = infoRows.first as Map;
      final mime = info['mime']?.toString() ?? '';
      if (!['image/jpeg', 'image/png', 'image/webp'].contains(mime)) continue;
      final url = info['thumburl']?.toString() ?? info['url']?.toString();
      final descriptionUrl = info['descriptionurl']?.toString();
      if (url == null || descriptionUrl == null ||
          !url.startsWith('https://') || !descriptionUrl.startsWith('https://')) {
        continue;
      }
      final meta = info['extmetadata'] is Map ? info['extmetadata'] as Map : const {};
      String field(String key) {
        final entry = meta[key];
        return entry is Map ? (entry['value']?.toString() ?? '') : '';
      }
      images.add(UniversityImage(
        url: url,
        descriptionUrl: descriptionUrl,
        title: (page['title']?.toString() ?? 'Wikimedia photograph').replaceFirst('File:', ''),
        artist: field('Artist'),
        license: field('LicenseShortName'),
      ));
      if (images.length >= 8) break;
    }
    return images;
  }

  void dispose() => _dio.close();
}
