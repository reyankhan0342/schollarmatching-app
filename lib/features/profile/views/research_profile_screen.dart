import 'package:flutter/material.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/gradient_header.dart';
import '../repositories/profile_repository.dart';

/// Research interests and methodology stored at /research-profile.
class ResearchProfileScreen extends StatefulWidget {
  const ResearchProfileScreen({super.key, required this.repository});
  final ProfileRepository repository;
  @override State<ResearchProfileScreen> createState() => _ResearchProfileScreenState();
}

class _ResearchProfileScreenState extends State<ResearchProfileScreen> {
  final _controllers = <String, TextEditingController>{
    for (final key in [
      'research_title', 'research_summary', 'research_interests',
      'research_keywords', 'preferred_research_fields', 'research_experience',
      'research_goals', 'preferred_methodology',
    ]) key: TextEditingController(),
  };
  static const _labels = <String, String>{
    'research_title': 'Research title',
    'research_summary': 'Research summary',
    'research_interests': 'Research interests (comma separated)',
    'research_keywords': 'Research keywords (comma separated)',
    'preferred_research_fields': 'Preferred research fields (comma separated)',
    'research_experience': 'Research experience',
    'research_goals': 'Research goals',
    'preferred_methodology': 'Preferred methodology',
  };
  static const _arrays = {'research_interests', 'research_keywords', 'preferred_research_fields'};
  bool _loading = true, _saving = false;
  String? _error;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final data = (await widget.repository.loadResearch()).data;
      for (final entry in _controllers.entries) {
        final value = data[entry.key];
        entry.value.text = value is List ? value.join(', ') : value?.toString() ?? '';
      }
    } catch (e) { _error = e.toString(); }
    finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _save() async {
    setState(() { _saving = true; _error = null; });
    try {
      await widget.repository.saveResearch({
        for (final entry in _controllers.entries)
          entry.key: _arrays.contains(entry.key)
            ? entry.value.text.split(RegExp(r'[,;\n]')).map((x) => x.trim())
                .where((x) => x.isNotEmpty).toSet().toList()
            : (entry.value.text.trim().isEmpty ? null : entry.value.text.trim()),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Research profile saved successfully')));
    } catch (e) { _error = e.toString(); }
    finally { if (mounted) setState(() => _saving = false); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Research profile')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(children: [
      const GradientHeader(title: 'Research interests',
        subtitle: 'Help find relevant researchers', icon: Icons.science_outlined),
      Padding(padding: AppSpacing.page, child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 14),
          child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        for (final field in _labels.entries) Padding(padding: const EdgeInsets.only(bottom: 14),
          child: TextField(controller: _controllers[field.key],
            maxLines: field.key == 'research_summary' || field.key == 'research_experience'
                || field.key == 'research_goals' ? 4 : 2,
            decoration: InputDecoration(labelText: field.value))),
        FilledButton.icon(onPressed: _saving ? null : _save,
          icon: const Icon(Icons.save_outlined),
          label: Text(_saving ? 'Saving...' : 'Save research profile')),
        const SizedBox(height: 25),
      ])),
    ]),
  );

  @override void dispose() {
    for (final controller in _controllers.values) { controller.dispose(); }
    super.dispose();
  }
}
