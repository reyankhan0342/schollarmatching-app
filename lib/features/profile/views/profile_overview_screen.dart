import 'package:flutter/material.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/gradient_header.dart';
import '../repositories/profile_repository.dart';

/// Aggregate student profile read-only summary, from /my-profile.
class ProfileOverviewScreen extends StatefulWidget {
  const ProfileOverviewScreen({super.key, required this.repository});
  final ProfileRepository repository;
  @override State<ProfileOverviewScreen> createState() => _ProfileOverviewScreenState();
}

class _ProfileOverviewScreenState extends State<ProfileOverviewScreen> {
  Map<String, dynamic> _profile = {};
  bool _loading = true;
  String? _error;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try { _profile = await widget.repository.fullProfile(); _error = null; }
    catch (e) { _error = e.toString(); }
    finally { if (mounted) setState(() => _loading = false); }
  }

  @override Widget build(BuildContext context) {
    final raw = _profile['summary'];
    final summary = raw is Map ? raw : const {};
    final account = _profile['account'] is Map ? _profile['account'] as Map : const {};
    final rows = <(String, String)>[
      ('Personal profile', summary['has_personal_profile'] == true ? 'Added' : 'Missing'),
      ('Research profile', summary['has_research_profile'] == true ? 'Added' : 'Missing'),
      ('PDF CV', summary['has_cv'] == true ? 'Uploaded' : 'Missing'),
      ('Education entries', '${summary['educations_count'] ?? 0}'),
      ('Research proposals', '${summary['research_proposals_count'] ?? 0}'),
      ('Work experiences', '${summary['work_experiences_count'] ?? 0}'),
      ('Projects', '${summary['projects_count'] ?? 0}'),
      ('Certifications', '${summary['certifications_count'] ?? 0}'),
      ('Publications', '${summary['publications_count'] ?? 0}'),
    ];
    return Scaffold(appBar: AppBar(title: const Text('My complete profile'),
      actions: [IconButton(onPressed: _loading ? null : _load,
        icon: const Icon(Icons.refresh), tooltip: 'Refresh')]),
      body: _loading ? const Center(child: CircularProgressIndicator())
        : ListView(children: [
          const GradientHeader(title: 'Profile overview',
            subtitle: 'Your academic information in one place', icon: Icons.fact_check_outlined),
          Padding(padding: AppSpacing.page, child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_error != null) Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
              if (_profile.isNotEmpty) ...[
                Text(account['name']?.toString() ?? 'Student',
                  style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(account['email']?.toString() ?? ''),
                const SizedBox(height: 16),
                for (final row in rows) Card(child: ListTile(
                  leading: const Icon(Icons.checklist_outlined),
                  title: Text(row.$1), trailing: Text(row.$2,
                    style: const TextStyle(fontWeight: FontWeight.bold)))),
              ],
            ])),
        ]));
  }
}
