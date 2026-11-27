import 'package:flutter/foundation.dart';
import '../models/outreach_message.dart';
import '../repositories/outreach_repository.dart';

class OutreachViewModel extends ChangeNotifier {
  OutreachViewModel(this.repository);
  final OutreachRepository repository;
  List<OutreachMessage> messages = [];
  bool connected = false, busy = false;
  String? connectedEmail, error;

  Future<void> load() async {
    await _run(() async {
      final status = await repository.gmailStatus();
      connected = status['connected'] == true;
      connectedEmail = status['email']?.toString();
      messages = await repository.list();
    });
  }

  Future<String?> connectUrl() async {
    String? url;
    final ok = await _run(() async { url = await repository.startGmailConnection(); });
    return ok ? url : null;
  }

  Future<bool> disconnect() async => _run(() async {
    await repository.disconnectGmail(); connected = false; connectedEmail = null;
  });

  Future<String?> generateEmailDraft({required String professorName,
      required String researchTopic, required String studentGoal,
      String? universityName}) async {
    String? draft;
    final ok = await _run(() async {
      draft = await repository.generateEmailDraft(
        professorName: professorName, researchTopic: researchTopic,
        studentGoal: studentGoal, universityName: universityName);
    });
    return ok ? draft : null;
  }

  Future<bool> saveDraft(Map<String, dynamic> data) async => _run(() async {
    await repository.draft(data); messages = await repository.list();
  });

  Future<bool> updateDraft(int id, Map<String, dynamic> data) async => _run(() async {
    await repository.updateDraft(id, data); messages = await repository.list();
  });

  Future<bool> send(int id) async => _run(() async {
    await repository.send(id); messages = await repository.list();
  });

  Future<bool> markReplied(int id) async => _run(() async {
    await repository.markReplied(id); messages = await repository.list();
  });

  Future<bool> delete(int id) async => _run(() async {
    await repository.remove(id); messages = await repository.list();
  });

  Future<bool> _run(Future<void> Function() operation) async {
    busy = true; error = null; notifyListeners();
    try { await operation(); return true; }
    catch (e) { error = e.toString(); return false; }
    finally { busy = false; notifyListeners(); }
  }
}
