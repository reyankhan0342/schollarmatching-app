import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/network/api_client.dart';

/// Researcher favorites are stored in the authenticated user's Laravel MySQL
/// account. University bookmarks continue to use the existing device shortlist
/// until a server-side university favorites endpoint is available.
class SavedItemsStore {
  const SavedItemsStore(this.api);

  final ApiClient api;
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static String _shortId(String id) => id.split('/').last.split(':').last;

  Future<String> _localKey() async {
    final result = await api.get('/auth/me');
    if (result is! Map || result['user'] is! Map) {
      throw StateError('Please sign in to manage saved universities.');
    }
    final user = result['user'] as Map;
    if (user['id'] == null) throw StateError('Account ID unavailable.');
    return 'scholarmatch_device_shortlist_${user['id']}';
  }

  Future<List<Map<String, dynamic>>> _localUniversities() async {
    final raw = await _storage.read(key: await _localKey());
    if (raw == null) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) => e['type'] == 'university')
        .toList();
  }

  /// Reads a page of server favorites. The Laravel list returns a paginator.
  Future<List<Map<String, dynamic>>> _serverResearchers({int page = 1}) async {
    // ApiClient.get() returns the nested Laravel `data` object.
    final response = await api.get('/saved-researchers?per_page=50&page=$page');
    if (response is! Map || response['researchers'] is! Map) {
      throw StateError('Unexpected saved researchers response.');
    }
    final paginator = response['researchers'] as Map;
    final rows = paginator['data'];
    if (rows is! List) throw StateError('Invalid saved researchers list.');
    return rows.whereType<Map>().map((row) {
      final r = Map<String, dynamic>.from(row);
      return <String, dynamic>{
        'type': 'researcher',
        'id': r['openalex_id']?.toString() ?? '',
        'name': r['name']?.toString() ?? '',
        'university': r['university_name']?.toString() ?? '',
        'university_openalex_id': r['university_id']?.toString() ?? '',
        'research_topic': r['research_topic']?.toString() ?? '',
        'saved_at': r['created_at']?.toString() ?? '',
      };
    }).toList();
  }

  /// Both types appear in the existing Saved Items screen, but only researcher
  /// favorites sync between devices. Loads every page to avoid missing items.
  Future<List<Map<String, dynamic>>> list() async {
    final researchers = <Map<String, dynamic>>[];
    for (var page = 1; page <= 100; page++) {
      final batch = await _serverResearchers(page: page);
      researchers.addAll(batch);
      if (batch.length < 50) break;
    }
    return [...researchers, ...await _localUniversities()];
  }

  Future<bool> contains(String type, String id) async {
    if (type == 'researcher') {
      final response = await api.get('/saved-researchers/${_shortId(id)}');
      if (response is! Map) throw StateError('Invalid favorite status.');
      return response['is_saved'] == true;
    }
    return (await _localUniversities())
        .any((item) => _shortId(item['id']?.toString() ?? '') == _shortId(id));
  }

  Future<bool> toggle({
    required String type,
    required String id,
    required String name,
    String university = '',
    String universityOpenAlexId = '',
    String researchTopic = '',
  }) async {
    if (type == 'researcher') {
      final shortId = _shortId(id);
      final wasSaved = await contains('researcher', shortId);
      if (wasSaved) {
        await api.action('DELETE', '/saved-researchers/$shortId');
        return false;
      }
      await api.send('POST', '/saved-researchers', data: {
        'openalex_id': shortId,
        'name': name,
        if (universityOpenAlexId.startsWith('I'))
          'university_id': universityOpenAlexId,
        if (university.trim().isNotEmpty) 'university_name': university,
        if (researchTopic.trim().isNotEmpty) 'research_topic': researchTopic,
      });
      return true;
    }

    if (type != 'university') throw ArgumentError('Unknown bookmark type.');
    final key = await _localKey();
    final items = await _localUniversities();
    final wasSaved =
        items.any((e) => _shortId(e['id']?.toString() ?? '') == _shortId(id));
    if (wasSaved) {
      items.removeWhere(
          (e) => _shortId(e['id']?.toString() ?? '') == _shortId(id));
    } else {
      items.insert(0, {
        'type': 'university',
        'id': id,
        'name': name,
        'university': university,
        'saved_at': DateTime.now().toIso8601String(),
      });
    }
    // Preserve older local researcher bookmarks for future migration, even
    // though the current UI reads server records as the source of truth.
    final raw = await _storage.read(key: key);
    final old = raw == null ? null : jsonDecode(raw);
    if (old is List) {
      items.addAll(old
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((e) => e['type'] == 'researcher'));
    }
    await _storage.write(key: key, value: jsonEncode(items));
    return !wasSaved;
  }
}
