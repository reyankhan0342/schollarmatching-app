import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/outreach_message.dart';

/// Gmail connection and student-owned outreach API boundary.
class OutreachRepository {
  const OutreachRepository(this.api);
  final ApiClient api;

  Future<Map<String, dynamic>> gmailStatus() async {
    final data = await api.get('/gmail/status');
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<String> startGmailConnection() async {
    final data = await api.send('POST', '/gmail/connect');
    final url = data is Map ? data['authorization_url']?.toString() : null;
    if (url == null || !url.startsWith('https://accounts.google.com/')) {
      throw const ApiException('Google authorization URL is invalid.');
    }
    return url;
  }

  Future<void> disconnectGmail() => api.action('DELETE', '/gmail/disconnect');

  Future<List<OutreachMessage>> list() async {
    final result = await api.get('/outreach');
    final page = result is Map ? result['messages'] : null;
    final rows = page is Map ? page['data'] : null;
    if (rows is! List) throw const ApiException('Invalid outreach list.');
    return rows.whereType<Map>().map(OutreachMessage.fromJson).toList();
  }

  Future<String> generateEmailDraft({required String professorName,
      required String researchTopic, required String studentGoal,
      String? universityName}) async {
    final result = await api.send('POST', '/ai/email-draft', data: {
      'professor_name': professorName,
      'university_name': universityName,
      'research_topic': researchTopic,
      'student_goal': studentGoal,
      'consent': true,
    });
    final text = result is Map ? result['draft']?.toString() : null;
    if (text == null || text.trim().isEmpty) {
      throw const ApiException('AI draft was empty.');
    }
    return text;
  }

  Future<OutreachMessage> draft(Map<String, dynamic> fields) async {
    final data = await api.send('POST', '/outreach', data: fields);
    return _message(data);
  }

  Future<OutreachMessage> updateDraft(int id, Map<String, dynamic> fields) async {
    final data = await api.send('PUT', '/outreach/$id', data: fields);
    return _message(data);
  }

  Future<OutreachMessage> send(int id) async {
    final data = await api.send('POST', '/outreach/$id/send');
    return _message(data);
  }

  Future<OutreachMessage> markReplied(int id) async {
    final data = await api.send('POST', '/outreach/$id/mark-replied');
    return _message(data);
  }

  Future<void> remove(int id) => api.action('DELETE', '/outreach/$id');

  OutreachMessage _message(dynamic data) {
    if (data is! Map || data['message'] is! Map) {
      throw const ApiException('Invalid outreach message response.');
    }
    return OutreachMessage.fromJson(data['message'] as Map);
  }
}
