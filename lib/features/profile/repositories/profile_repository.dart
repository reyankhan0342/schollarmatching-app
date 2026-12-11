import 'dart:typed_data';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/profile_models.dart';
import '../models/profile_schemas.dart';

/// Maps Flutter profile entities to verified Laravel /api/v1 routes and envelopes.
class ProfileRepository {
  const ProfileRepository(this.api);
  final ApiClient api;

  Map<String, dynamic> _object(dynamic value, String key) {
    if (value is! Map) throw const ApiException('Invalid API data format.');
    final item = value[key];
    if (item == null) return <String, dynamic>{};
    if (item is! Map) throw ApiException('Invalid $key response.');
    return Map<String, dynamic>.from(item);
  }

  Future<StudentProfileRecord> load() async =>
      StudentProfileRecord(_object(await api.get('/profile'), 'profile'));

  Future<StudentProfileRecord> save(Map<String, dynamic> fields) async =>
      StudentProfileRecord(_object(await api.send('PUT', '/profile', data: fields), 'profile'));

  Future<StudentProfileRecord> loadResearch() async =>
      StudentProfileRecord(_object(await api.get('/research-profile'), 'research_profile'));

  Future<StudentProfileRecord> saveResearch(Map<String, dynamic> fields) async =>
      StudentProfileRecord(_object(await api.send('PUT', '/research-profile', data: fields), 'research_profile'));

  String _path(ProfileSchema schema) => '/${schema.slug}';
  String _listKey(ProfileSchema schema) => switch (schema.slug) {
    'educations' => 'educations',
    'work-experiences' => 'experiences',
    'research-proposals' => 'proposals',
    'projects' => 'projects',
    'certifications' => 'certifications',
    'publications' => 'publications',
    _ => throw ApiException('Unsupported profile section: ${schema.slug}'),
  };

  String _itemKey(ProfileSchema schema) => switch (schema.slug) {
    'educations' => 'education',
    'work-experiences' => 'experience',
    'research-proposals' => 'proposal',
    'projects' => 'project',
    'certifications' => 'certification',
    'publications' => 'publication',
    _ => throw ApiException('Unsupported profile section: ${schema.slug}'),
  };

  Future<List<ProfileItem>> list(ProfileSchema schema) async {
    final data = await api.get(_path(schema));
    if (data is! Map || data[_listKey(schema)] is! List) {
      throw const ApiException('Invalid profile collection response.');
    }
    final items = data[_listKey(schema)] as List;
    return items.whereType<Map>()
      .map((item) => ProfileItem(Map<String, dynamic>.from(item))).toList();
  }

  Future<ProfileItem> detail(ProfileSchema schema, String id) async =>
      ProfileItem(_object(await api.get('${_path(schema)}/$id'), _itemKey(schema)));

  Future<ProfileItem> create(ProfileSchema schema, Map<String, dynamic> fields) async =>
      ProfileItem(_object(await api.send('POST', _path(schema), data: fields), _itemKey(schema)));

  Future<ProfileItem> update(ProfileSchema schema, String id, Map<String, dynamic> fields) async =>
      ProfileItem(_object(await api.send('PUT', '${_path(schema)}/$id', data: fields), _itemKey(schema)));

  Future<void> delete(ProfileSchema schema, String id) =>
      api.action('DELETE', '${_path(schema)}/$id');

  String? _documentPath(ProfileSchema schema, String id, {String type = 'degree'}) {
    if (schema.slug == 'research-proposals') return '/research-proposals/$id/document';
    if (schema.slug == 'educations' && (type == 'degree' || type == 'transcript')) {
      return '/educations/$id/documents/$type';
    }
    return null;
  }

  Future<void> uploadAttachment(ProfileSchema schema, String id, String path, {String type = 'degree'}) async {
    final endpoint = _documentPath(schema, id, type: type);
    if (endpoint == null) throw const ApiException('Documents are not supported for this record.');
    await api.upload(endpoint, 'file', path);
  }

  Future<List<int>> downloadAttachment(ProfileSchema schema, String id, {String type = 'degree'}) async {
    final endpoint = _documentPath(schema, id, type: type);
    if (endpoint == null) throw const ApiException('Documents are not supported for this record.');
    return api.download('$endpoint/download');
  }

  Future<void> deleteAttachment(ProfileSchema schema, String id, {String type = 'degree'}) async {
    final endpoint = _documentPath(schema, id, type: type);
    if (endpoint == null) throw const ApiException('Documents are not supported for this record.');
    await api.action('DELETE', endpoint);
  }

  Future<Map<String, dynamic>> getCv() async => _object(await api.get('/cv'), 'cv');
  /// Retains path-based uploads for existing callers.
  Future<void> uploadCv(String path) async {
    await api.upload('/cv', 'file', path);
  }

  /// Used by CvScreen on Android, where document picker paths may be temporary.
  Future<Map<String, dynamic>> uploadCvData(
    Uint8List bytes, {
    required String fileName,
  }) async {
    final data = await api.uploadBytes(
      '/cv',
      'file',
      bytes,
      fileName: fileName,
    );
    return _object(data, 'cv');
  }
  Future<List<int>> downloadCv() => api.download('/cv/download');
  Future<void> deleteCv() => api.action('DELETE', '/cv');

  Future<Map<String, dynamic>> fullProfile() async {
    final data = await api.get('/my-profile');
    if (data is! Map) throw const ApiException('Invalid complete student profile.');
    return Map<String, dynamic>.from(data);
  }

  Future<void> resetPersonalProfile(String password) =>
      api.action('DELETE', '/profile', data: {
        'current_password': password, 'confirmation': 'RESET',
      });

  Future<void> resetResearchProfile(String password) =>
      api.action('DELETE', '/research-profile', data: {
        'current_password': password, 'confirmation': 'RESET',
      });

  Future<void> deleteAccount(String password) =>
      api.action('DELETE', '/account', data: {
        'current_password': password, 'confirmation': 'DELETE MY ACCOUNT',
      });

  Future<Map<String, dynamic>> account() async =>
      _object(await api.get('/auth/me'), 'user');

  Future<Map<String, dynamic>> updateAccount(Map<String, dynamic> fields) async =>
      _object(await api.send('PUT', '/account', data: fields), 'account');

  Future<void> changePassword(String currentPassword, String newPassword) =>
      api.action('PUT', '/account/password', data: {
        'current_password': currentPassword, 'password': newPassword,
        'password_confirmation': newPassword,
      });
}
