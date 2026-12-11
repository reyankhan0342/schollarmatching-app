import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../models/professor_match_models.dart';
import '../repositories/professor_match_repository.dart';
import '../viewmodels/professor_match_viewmodel.dart';

/// Native Flutter UI for the existing proposal-only Laravel professor agent.
class ProfessorMatchScreen extends StatefulWidget {
  const ProfessorMatchScreen({super.key, required this.api});
  final ApiClient api;

  @override
  State<ProfessorMatchScreen> createState() => _ProfessorMatchScreenState();
}

class _ProfessorMatchScreenState extends State<ProfessorMatchScreen> {
  late final ProfessorMatchViewModel vm;
  final TextEditingController search = TextEditingController();
  String query = '';

  @override
  void initState() {
    super.initState();
    vm = ProfessorMatchViewModel(ProfessorMatchRepository(widget.api));
    vm.addListener(_refresh);
    vm.load();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _copyLink(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Official profile link copied')),
      );
  }

  Future<void> _openLink(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return;
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        await _copyLink(value);
      }
    } catch (_) {
      await _copyLink(value);
    }
  }

  Widget _professorCard(MatchingProfessor person) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
                child: Text(
                    person.name.isEmpty ? '?' : person.name[0].toUpperCase())),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(person.name,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  Text(person.title),
                  if (person.department.isNotEmpty)
                    Text(person.department,
                        style: Theme.of(context).textTheme.bodySmall),
                ])),
            Chip(label: Text('${person.matchScore} pts')),
          ]),
          if (person.researchAreas.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
                spacing: 5,
                runSpacing: 5,
                children: person.researchAreas
                    .map((area) => Chip(label: Text(area)))
                    .toList()),
          ],
          if (person.matchReason.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(person.matchReason),
          ],
          if (person.verificationNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(person.verificationNote,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
          ],
          if (person.officialProfileUrl.isNotEmpty) ...[
            const SizedBox(height: 10),
            SelectableText(person.officialProfileUrl,
                style: TextStyle(color: scheme.primary)),
            Wrap(spacing: 8, children: [
              TextButton.icon(
                  onPressed: () => _openLink(person.officialProfileUrl),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open official profile')),
              TextButton.icon(
                  onPressed: () => _copyLink(person.officialProfileUrl),
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Copy link')),
            ]),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = vm.universities
        .where((u) => u.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
    final ready = vm.proposals.where((p) => p.ready).toList();
    final result = vm.result;

    return Scaffold(
      appBar: AppBar(title: const Text('AI Professor Finder'), actions: [
        IconButton(
            onPressed: vm.loading || vm.searching ? null : vm.load,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh)),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Find professors for your research',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Choose a university and a saved Ready research proposal. '
            'ScholarMatch searches official faculty pages and returns matches based only on that proposal.'),
        const SizedBox(height: 16),
        if (vm.loading) const LinearProgressIndicator(),
        if (vm.error != null) ...[
          const SizedBox(height: 8),
          Text(vm.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
          TextButton(
              onPressed: vm.loading || vm.searching ? null : vm.load,
              child: const Text('Retry loading')),
        ],
        if (!vm.loading) ...[
          Text('Research proposal',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (ready.isEmpty)
            const Card(
                child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                        'No Ready research proposal found. Create or update your proposal in Profile and mark it Ready.')))
          else
            DropdownButtonFormField<int>(
              key: ValueKey(vm.selectedProposal?.id),
              initialValue: vm.selectedProposal?.id,
              decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Saved research proposal'),
              isExpanded: true,
              items: ready
                  .map((p) => DropdownMenuItem(
                      value: p.id,
                      child: Text(p.title, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: vm.searching
                  ? null
                  : (id) {
                      if (id == null) return;
                      for (final p in ready) {
                        if (p.id == id) {
                          vm.selectProposal(p);
                          break;
                        }
                      }
                    },
            ),
          const SizedBox(height: 19),
          Text('Select university',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
              controller: search,
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search university name',
                  border: OutlineInputBorder()),
              onChanged: (value) => setState(() => query = value)),
          const SizedBox(height: 6),
          Text('${filtered.length} universities',
              style: Theme.of(context).textTheme.bodySmall),
          if (vm.universities.isEmpty)
            const Padding(
                padding: EdgeInsets.all(12),
                child: Text('No universities loaded from Laravel API.')),
          SizedBox(
              height: 260,
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (_, i) {
                  final u = filtered[i];
                  return Card(
                      child: ListTile(
                    leading: const Icon(Icons.account_balance_outlined),
                    title: Text(u.name),
                    subtitle: Text(u.country),
                    trailing: vm.selectedUniversity?.id == u.id
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : const Icon(Icons.chevron_right),
                    selected: vm.selectedUniversity?.id == u.id,
                    onTap: vm.searching ? null : () => vm.selectUniversity(u),
                  ));
                },
              )),
          const SizedBox(height: 14),
          if (vm.selectedUniversity != null)
            Text('Selected: ${vm.selectedUniversity!.name}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: vm.searching ||
                    vm.loading ||
                    vm.selectedUniversity == null ||
                    vm.selectedProposal == null
                ? null
                : vm.findProfessors,
            icon: vm.searching
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.auto_awesome),
            label: Text(vm.searching
                ? 'Searching official faculty profiles...'
                : 'Find matching professors'),
          ),
          if (vm.searching) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(),
            const Text(
                'The AI web search and faculty verification may take some time.'),
          ],
        ],
        if (result != null) ...[
          const SizedBox(height: 26),
          Text('Matching professors (${result.professors.length})',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          if (result.professors.isEmpty)
            const Card(
                child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                        'No professor passed the current official-profile and proposal-relevance checks. '
                        'This does not mean the university has no suitable professors.'))),
          for (final person in result.professors) _professorCard(person),
          if (result.coverageNote.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(result.coverageNote,
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ]),
    );
  }

  @override
  void dispose() {
    vm.removeListener(_refresh);
    vm.dispose();
    search.dispose();
    super.dispose();
  }
}
