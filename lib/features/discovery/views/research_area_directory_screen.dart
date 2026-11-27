import 'package:flutter/material.dart';
import 'package:scholar_match_app/features/dashboard/services/research_match_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../profile/repositories/profile_repository.dart';
import '../models/research_area.dart';
import '../models/university.dart';
import '../repositories/professor_repository.dart';
import '../viewmodels/research_area_viewmodel.dart';
import 'professor_detail_screen.dart';

/// Each thematic area opens researchers whose OpenAlex topics match it.
/// This is not a verified university faculty employment directory.
class ResearchAreaDirectoryScreen extends StatefulWidget {
  const ResearchAreaDirectoryScreen({
    super.key,
    required this.university,
    required this.area,
    this.profileRepository,
  });
  final University university;
  final ResearchArea area;
  final ProfileRepository? profileRepository;

  @override
  State<ResearchAreaDirectoryScreen> createState() =>
      _ResearchAreaDirectoryScreenState();
}

class _ResearchAreaDirectoryScreenState
    extends State<ResearchAreaDirectoryScreen> {
  late final ResearchAreaViewModel vm = ResearchAreaViewModel(
    universityId: widget.university.id,
    area: widget.area,
  );
  final matching = ResearchMatchService();
  final interestsController = TextEditingController();
  List<String> interests = [];

  @override
  void initState() {
    super.initState();
    vm.addListener(_changed);
    vm.refresh();
    _readStudentInterests();
  }

  Future<void> _readStudentInterests() async {
    final repo = widget.profileRepository;
    if (repo == null) return;
    try {
      final profile = await repo.loadResearch();
      if (!mounted) return;
      interests = profile.interests;
      interestsController.text = interests.join(', ');
      setState(() {});
    } catch (_) {
      // Profile is optional: guest users can browse researchers too.
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _openResearcher(String id) {
    // The detail screen uses this shared instance, owned by the viewmodel.
    // Do not dispose it while the detail screen is open.
    Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProfessorDetailScreen(
            professorId: id,
            university: widget.university,
            interests: interests,
            repository: vm.professors,
            matching: matching,
            profileRepository: widget.profileRepository,
          ),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Research area')),
      body: RefreshIndicator(
        onRefresh: vm.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 38),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.violet],
                ),
                borderRadius: BorderRadius.circular(23),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.biotech_outlined,
                      color: Colors.white, size: 37),
                  const SizedBox(height: 13),
                  Text(widget.area.name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(widget.university.name,
                      style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            const SizedBox(height: 15),
            Text(
              'Research topic grouping based on OpenAlex. Not an official '
              'faculty or department staff roster. Author affiliation and '
              'academic rank must be verified with the university.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 15),
            TextField(
              controller: interestsController,
              decoration: const InputDecoration(
                labelText: 'My research interests (optional)',
                hintText: 'Machine learning, robotics',
                prefixIcon: Icon(Icons.psychology_outlined),
              ),
              onChanged: (value) => setState(() {
                interests = value
                    .split(RegExp(r'[,;\n]'))
                    .map((item) => item.trim())
                    .where((item) => item.isNotEmpty)
                    .toList();
              }),
            ),
            const SizedBox(height: 18),
            Text(
                '${vm.researchers.length} matching researchers found '
                'in ${vm.page} scanned page(s)',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 11),
            if (vm.error != null) ...[
              Text(vm.error!, style: TextStyle(color: theme.colorScheme.error)),
              const SizedBox(height: 9),
            ],
            for (final person in vm.researchers)
              Card(
                margin: const EdgeInsets.only(bottom: 11),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: CircleAvatar(
                    backgroundColor: AppColors.lavender,
                    child: Text(
                        person.name.isNotEmpty
                            ? person.name.substring(0, 1)
                            : '?',
                        style: const TextStyle(color: AppColors.primary)),
                  ),
                  title: Text(person.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${person.worksCount} publications • '
                          '${person.citations} citations'),
                      if (person.topics.isNotEmpty)
                        Text(person.topics.take(2).join(' · '),
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                      if (interests.isNotEmpty)
                        Text(
                            'Research match: '
                            '${matching.calculate(person, interests).score}% '
                            'keyword overlap',
                            style: const TextStyle(color: AppColors.green)),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openResearcher(person.id),
                ),
              ),
            if (vm.loading)
              const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator())),
            if (!vm.loading && vm.researchers.isEmpty && vm.error == null)
              const Padding(
                padding: EdgeInsets.all(15),
                child: Text('No matching researchers found in scanned '
                    'records yet. Load another page to continue.'),
              ),
            if (!vm.loading && vm.hasMore)
              FilledButton.icon(
                onPressed: vm.loadMore,
                icon: const Icon(Icons.expand_more),
                label: const Text('Scan more university researchers'),
              ),
            if (!vm.loading && !vm.hasMore)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('End of available OpenAlex author pages.'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    vm.removeListener(_changed);
    interestsController.dispose();
    vm.dispose();
    super.dispose();
  }
}
