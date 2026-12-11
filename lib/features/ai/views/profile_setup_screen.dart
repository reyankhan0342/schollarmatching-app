import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../profile/models/profile_schemas.dart';
import '../../profile/repositories/profile_repository.dart';
import '../../profile/views/cv_screen.dart';
import '../models/ai_models.dart';
import '../repositories/ai_repository.dart';

/// Four essential steps only: Personal, Education, PDF CV, Proposal.
/// Saves to existing Laravel tables instead of duplicating the student profile.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key, required this.profile, required this.ai,
    required this.onFinished, this.editing = false});
  final ProfileRepository profile;
  final AiRepository ai;
  final VoidCallback onFinished;
  final bool editing;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  static const _titles = [
    'Personal details', 'Academic background', 'Upload your CV', 'Research proposal',
  ];
  final Map<String, TextEditingController> _fields = {
    for (final key in [
      'country', 'city', 'bio', 'qualification_level', 'institution_name',
      'degree_title', 'field_of_study', 'cgpa', 'title', 'research_field',
      'abstract', 'target_degree',
    ]) key: TextEditingController(),
  };
  bool _loading = true, _saving = false, _consent = false;
  int _step = 0;
  String? _error;
  String? _educationId, _proposalId;
  MatchReadiness? _readiness;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _value(String key) => _fields[key]!.text.trim();

  Map<String, dynamic> _map(dynamic source) => source is Map
      ? Map<String, dynamic>.from(source) : <String, dynamic>{};
  List _list(dynamic source) => source is List ? source : const [];

  Future<void> _load() async {
    try {
      final result = await Future.wait<dynamic>([
        widget.profile.fullProfile(), widget.ai.readiness(),
      ]);
      final profile = result[0] as Map<String, dynamic>;
      final ready = result[1] as MatchReadiness;
      final personal = _map(profile['personal_profile']);
      final educations = _list(profile['educations']);
      final proposals = _list(profile['research_proposals']);
      final Map<String, dynamic> education = educations.isNotEmpty
          ? _map(educations.first) : <String, dynamic>{};
      final Map<String, dynamic> proposal = proposals.isNotEmpty
          ? _map(proposals.first) : <String, dynamic>{};
      for (final entry in <String, dynamic>{
        ...personal, ...education, ...proposal,
      }.entries) {
        if (_fields.containsKey(entry.key) && entry.value != null) {
          _fields[entry.key]!.text = entry.value.toString();
        }
      }
      _educationId = education['id']?.toString();
      _proposalId = proposal['id']?.toString();
      _readiness = ready;
      _consent = ready.aiConsent;
      if (!widget.editing) {
        final firstIncomplete = ready.steps.indexWhere((s) => !s.complete);
        _step = firstIncomplete < 0 ? 3 : firstIncomplete;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveCurrent() async {
    setState(() { _saving = true; _error = null; });
    try {
      switch (_step) {
        case 0:
          if (_value('country').isEmpty) throw StateError('Enter your country.');
          await widget.profile.save({
            'country': _value('country'), 'city': _value('city'), 'bio': _value('bio'),
          });
          break;
        case 1:
          if (_value('qualification_level').isEmpty || _value('institution_name').isEmpty) {
            throw StateError('Enter qualification and institution.');
          }
          final fields = <String, dynamic>{
            'qualification_level': _value('qualification_level'),
            'institution_name': _value('institution_name'),
            'degree_title': _value('degree_title'),
            'field_of_study': _value('field_of_study'),
            if (_value('cgpa').isNotEmpty) 'cgpa': double.tryParse(_value('cgpa')),
          };
          if (_value('cgpa').isNotEmpty && fields['cgpa'] == null) {
            throw StateError('CGPA must be a valid number.');
          }
          final saved = _educationId == null
              ? await widget.profile.create(ProfileSchemas.education, fields)
              : await widget.profile.update(ProfileSchemas.education, _educationId!, fields);
          _educationId = saved.id;
          break;
        case 2:
          final cv = await widget.profile.getCv();
          if (cv.isEmpty) throw StateError('Please upload your PDF CV first.');
          break;
        case 3:
          if (_value('title').isEmpty || _value('research_field').isEmpty) {
            throw StateError('Enter a proposal title and research field.');
          }
          final fields = <String, dynamic>{
            'title': _value('title'),
            'research_field': _value('research_field'),
            'abstract': _value('abstract'),
            'target_degree': _value('target_degree'),
          };
          final saved = _proposalId == null
              ? await widget.profile.create(ProfileSchemas.proposals, fields)
              : await widget.profile.update(ProfileSchemas.proposals, _proposalId!, fields);
          _proposalId = saved.id;
          break;
      }
      _readiness = await widget.ai.readiness();
      if (!mounted) return;
      if (_step < 3) {
        setState(() => _step++);
      } else {
        // Existing data remains private unless the student explicitly enables AI.
        await widget.ai.setConsent(_consent);
        if (mounted) widget.onFinished();
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openCv() async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CvScreen(repository: widget.profile),
    ));
    try {
      _readiness = await widget.ai.readiness();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _proposalDocument() async {
    if (_proposalId == null) {
      if (_value('title').isEmpty || _value('research_field').isEmpty) {
        setState(() => _error = 'Enter the title and research field before adding a file.');
        return;
      }
      try {
        final created = await widget.profile.create(ProfileSchemas.proposals, {
          'title': _value('title'),
          'research_field': _value('research_field'),
          'abstract': _value('abstract'),
          'target_degree': _value('target_degree'),
        });
        _proposalId = created.id;
      } catch (e) {
        if (mounted) setState(() => _error = e.toString());
        return;
      }
    }
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom, allowedExtensions: ['pdf', 'doc', 'docx']);
    if (picked == null || picked.files.single.path == null) return;
    if (picked.files.single.size > 2 * 1024 * 1024) {
      setState(() => _error = 'Maximum proposal document size is 2 MB.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await widget.profile.uploadAttachment(ProfileSchemas.proposals,
          _proposalId!, picked.files.single.path!);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Research proposal document uploaded.')));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _input(String key, String label, {int lines = 1}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: _fields[key],
      maxLines: lines,
      keyboardType: key == 'cgpa' ? const TextInputType.numberWithOptions(decimal: true) : null,
      decoration: InputDecoration(labelText: label, alignLabelWithHint: lines > 1),
    ),
  );

  Widget _fieldsForStep() {
    switch (_step) {
      case 0:
        return Column(children: [
          _input('country', 'Country *'),
          _input('city', 'City'),
          _input('bio', 'About yourself, achievements and goals', lines: 3),
        ]);
      case 1:
        return Column(children: [
          _input('qualification_level', 'Qualification (BS, MS, PhD) *'),
          _input('institution_name', 'School / University *'),
          _input('degree_title', 'Degree title'),
          _input('field_of_study', 'Field of study / major'),
          _input('cgpa', 'CGPA (optional)'),
        ]);
      case 2:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Upload a PDF CV, maximum 2 MB. The PDF itself will be analyzed '
              'by Gemini only if you enable AI matching.'),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.upload_file),
            onPressed: _openCv,
            label: const Text('Open CV upload / replace'),
          ),
          const SizedBox(height: 8),
          if (_readiness?.steps.any((s) => s.id == 'cv' && s.complete) == true)
            const Text('CV uploaded successfully', style: TextStyle(color: Colors.green)),
        ]);
      default:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _input('title', 'Research proposal title *'),
          _input('research_field', 'Research field *'),
          _input('abstract', 'Research summary / abstract', lines: 4),
          _input('target_degree', 'Target degree (MS, PhD)'),
          OutlinedButton.icon(
            onPressed: _saving ? null : _proposalDocument,
            icon: const Icon(Icons.attach_file),
            label: const Text('Attach proposal file (optional)'),
          ),
          const SizedBox(height: 18),
          CheckboxListTile(
            value: _consent,
            onChanged: (v) => setState(() => _consent = v ?? false),
            title: const Text('Enable AI university/professor matching'),
            subtitle: const Text('If enabled, personal academic details and uploaded PDF CV '
                'and PDF proposal are shared with Google Gemini for analysis. '
                'Do not enable if you do not want this data sent to Google.'),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.editing ? 'Edit matching profile' : 'Complete your profile')),
      body: _loading ? const Center(child: CircularProgressIndicator())
          : SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
              const Text('ScholarMatch setup', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('Only the essential details for your university and researcher matching test.'),
              const SizedBox(height: 16),
              LinearProgressIndicator(value: (_step + 1) / 4, minHeight: 6),
              const SizedBox(height: 12),
              Text('Step ${_step + 1} of 4: ${_titles[_step]}',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12),
                child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
              _fieldsForStep(),
              const SizedBox(height: 14),
              FilledButton.icon(onPressed: _saving ? null : _saveCurrent,
                icon: Icon(_step == 3 ? Icons.check_circle_outline : Icons.arrow_forward),
                label: Text(_saving ? 'Saving...' : _step == 3 ? 'Finish profile setup' : 'Save and continue')),
              if (_step > 0) TextButton.icon(
                onPressed: _saving ? null : () => setState(() { _step--; _error = null; }),
                icon: const Icon(Icons.arrow_back), label: const Text('Previous step')),
              if (widget.editing) TextButton(
                onPressed: widget.onFinished, child: const Text('Return to dashboard')),
            ])),
    );
  }

  @override
  void dispose() {
    for (final controller in _fields.values) { controller.dispose(); }
    super.dispose();
  }
}
