import 'package:flutter/material.dart';
import '../../outreach/repositories/outreach_repository.dart';
import '../models/ai_models.dart';
import '../repositories/ai_repository.dart';

/// Generates a personalized draft from the private Laravel student profile.
/// Saving does NOT send mail. The professor email must be checked by the student.
class AiEmailComposerScreen extends StatefulWidget {
  const AiEmailComposerScreen({super.key, required this.ai,
    required this.university, required this.researcher});
  final AiRepository ai;
  final AiUniversity university;
  final AiResearcher researcher;

  @override
  State<AiEmailComposerScreen> createState() => _AiEmailComposerScreenState();
}

class _AiEmailComposerScreenState extends State<AiEmailComposerScreen> {
  final _recipient = TextEditingController();
  final _subject = TextEditingController();
  final _body = TextEditingController();
  String _from = '';
  String? _error;
  bool _loading = true, _saving = false, _gmailConnected = false;
  bool _attachCv = true;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  Future<void> _generate() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      final draft = await widget.ai.emailDraft(
        researcher: widget.researcher, university: widget.university);
      if (!mounted) return;
      _subject.text = draft.subject;
      _body.text = draft.body;
      _from = draft.from;
      _gmailConnected = draft.gmailConnected;
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_subject.text.trim().isEmpty || _body.text.trim().isEmpty) {
      setState(() => _error = 'Subject and email body are required.');
      return;
    }
    final address = _recipient.text.trim();
    if (address.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)) {
      setState(() => _error = 'Enter a valid professor email, or leave To empty for now.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await OutreachRepository(widget.ai.api).draft({
        'professor_name': widget.researcher.name,
        'professor_email': address.isEmpty ? null : address,
        'university_name': widget.university.name,
        'subject': _subject.text.trim(),
        'body': _body.text.trim(),
        'attach_cv': _attachCv,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draft saved to Outreach. No email was sent.')));
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Email Draft')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(child: ListView(padding: const EdgeInsets.all(18), children: [
              if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
              const Text('From', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              SelectableText(_from.isEmpty ? '(Unknown)' : _from),
              if (!_gmailConnected) const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Gmail not connected. This is a draft, not a sending address.',
                    style: TextStyle(fontSize: 12)),
              ),
              const SizedBox(height: 18),
              TextField(controller: _recipient, keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    labelText: 'To (verified professor email, if known)',
                    helperText: 'OpenAlex does not provide verified email addresses.'),
              ),
              const SizedBox(height: 16),
              TextField(controller: _subject,
                decoration: const InputDecoration(labelText: 'Subject')),
              const SizedBox(height: 16),
              TextField(controller: _body, minLines: 10, maxLines: 22,
                decoration: const InputDecoration(labelText: 'Email', alignLabelWithHint: true)),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                value: _attachCv,
                onChanged: (v) => setState(() => _attachCv = v),
                title: const Text('Attach my uploaded CV when sending'),
              ),
              const Text('AI generated this draft using your academic profile, proposal and CV. '
                  'Check every claim and the recipient address before sending.',
                  style: TextStyle(fontSize: 12)),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Saving...' : 'Save to Outreach drafts'),
              ),
              TextButton.icon(
                onPressed: _saving ? null : _generate,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Regenerate with AI'),
              ),
            ])),
    );
  }

  @override
  void dispose() {
    _recipient.dispose(); _subject.dispose(); _body.dispose();
    super.dispose();
  }
}
