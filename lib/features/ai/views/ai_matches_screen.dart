import 'package:flutter/material.dart';

import '../models/ai_models.dart';
import '../viewmodels/ai_matches_viewmodel.dart';
import 'ai_email_composer_screen.dart';

/// AI research-fit matches for Chinese universities.
/// Scores represent research relevance, not admission probability.
class AiMatchesScreen extends StatelessWidget {
  const AiMatchesScreen({
    super.key,
    required this.vm,
    this.preview = false,
  });

  final AiMatchesViewModel vm;
  final bool preview;

  void _compose(
    BuildContext context,
    AiUniversity university,
    AiResearcher researcher,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AiEmailComposerScreen(
          ai: vm.repository,
          university: university,
          researcher: researcher,
        ),
      ),
    );
  }

  Color _scoreColor(BuildContext context, int score) {
    if (score >= 80) return const Color(0xFF16835D);
    if (score >= 40) return const Color(0xFF2466B0);
    return Theme.of(context).colorScheme.secondary;
  }

  Widget _scoreBadge(BuildContext context, int score) {
    final color = _scoreColor(context, score);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('$score', style: TextStyle(color: color, fontSize: 19,
          fontWeight: FontWeight.w800)),
        Text('Match points', style: TextStyle(color: color, fontSize: 10,
          fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _researcher(
    BuildContext context,
    AiUniversity university,
    AiResearcher researcher,
  ) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor:
                    theme.colorScheme.primary.withValues(alpha: 0.08),
                child: Icon(
                  Icons.person_outline,
                  color: theme.colorScheme.primary,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      researcher.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Researcher',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${researcher.score}% fit',
                style: TextStyle(
                  color: _scoreColor(context, researcher.score),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          if (researcher.reason.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              researcher.reason,
              style: theme.textTheme.bodyMedium,
            ),
          ],
          if (researcher.papers.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Related publication',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              researcher.papers.first,
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _compose(
                context,
                university,
                researcher,
              ),
              icon: const Icon(Icons.edit_note_outlined, size: 20),
              label: const Text('Draft email'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _university(
    BuildContext context,
    AiUniversity university,
    int rank,
  ) {
    final theme = Theme.of(context);
    final score = university.score;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.account_balance_outlined,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        university.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '#$rank  •  ${university.city.isEmpty ? 'China' : '${university.city}, China'}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _scoreBadge(context, score),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 7, children: [
              _tag(context, '${university.csResearchCount} CS works', Icons.science_outlined),
              if (university.directResearchCount > 0)
                _tag(context, '${university.directResearchCount} direct', Icons.check_circle_outline),
              if (university.relatedResearchCount > 0)
                _tag(context, '${university.relatedResearchCount} related', Icons.hub_outlined),
              if (university.matchLevel.isNotEmpty)
                _tag(context, university.matchLevel, Icons.insights_outlined),
            ]),
            if (university.matchedTopics.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Matched research topics', style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700)),
              const SizedBox(height: 7),
              for (final topic in university.matchedTopics.take(preview ? 2 : 5))
                Padding(padding: const EdgeInsets.only(bottom: 5),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.check_circle_outline, size: 16,
                      color: theme.colorScheme.primary),
                    const SizedBox(width: 7),
                    Expanded(child: Text('${topic.name} (${topic.count})',
                      style: theme.textTheme.bodySmall)),
                  ])),
            ],
            const SizedBox(height: 14),
            Text(
              'Why this university matches',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              university.reason.trim().isEmpty
                  ? 'No detailed research-fit explanation is available.'
                  : university.reason,
              style: theme.textTheme.bodyMedium,
            ),
            if (university.evidence.isNotEmpty) ...[
              const SizedBox(height: 13),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          color: theme.colorScheme.primary,
                          size: 17,
                        ),
                        const SizedBox(width: 7),
                        const Expanded(
                          child: Text(
                            'Research evidence',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      university.evidence.first,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.groups_outlined, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Related researchers',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${university.researchers.length}',
                  style: theme.textTheme.labelLarge,
                ),
              ],
            ),
            if (university.researchers.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'No researcher with a supported AI match '
                  'was returned for this university.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            for (final researcher in university.researchers.take(
              preview ? 1 : university.researchers.length,
            ))
              _researcher(context, university, researcher),
          ],
        ),
      ),
    );
  }

  Widget _tag(BuildContext context, String label, IconData icon) {
    final theme = Theme.of(context);
    return Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(9)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: theme.colorScheme.primary),
        const SizedBox(width: 5),
        Text(label, style: theme.textTheme.labelSmall),
      ]));
  }

  Widget _notice(
    BuildContext context,
    String message, {
    IconData icon = Icons.info_outline,
    bool error = false,
  }) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color:
                  error ? theme.colorScheme.error : theme.colorScheme.primary,
              size: 21,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: error ? theme.colorScheme.error : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: vm,
      builder: (context, _) {
        final theme = Theme.of(context);
        final readiness = vm.readiness;
        final displayed = preview ? vm.topUniversities.take(5).toList()
            : vm.universities;

        return RefreshIndicator(
          onRefresh: preview ? vm.load : vm.refreshAll,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (!preview && notification.metrics.extentAfter < 400 &&
                  !vm.loadingAll && vm.hasMore && vm.canMatch) {
                vm.loadMore();
              }
              return false;
            },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      preview
                          ? 'Recommended for you'
                          : 'Your AI research matches',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh AI matches',
                    onPressed: vm.loading || vm.loadingAll ? null :
                        (preview ? vm.load : vm.refreshAll),
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Chinese institution research rankings based on your saved profile. '
                'Verify degree programs before applying.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              if (vm.loading) ...[
                const LinearProgressIndicator(minHeight: 3),
                const SizedBox(height: 12),
                _notice(
                  context,
                  'Loading research-based Chinese university matches...',
                  icon: Icons.auto_awesome_outlined,
                ),
              ],
              if (vm.error != null) ...[
                _notice(
                  context,
                  vm.error!,
                  icon: Icons.error_outline,
                  error: true,
                ),
                const SizedBox(height: 8),
              ],
              if (readiness != null && !readiness.complete)
                _notice(
                  context,
                  'Complete your personal profile, academic '
                  'background, CV and research proposal to '
                  'enable AI matching.',
                  icon: Icons.assignment_outlined,
                ),
              if (readiness?.complete == true && readiness?.aiConsent == false)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Enable AI matching',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Allow ScholarMatch to use your saved academic and research '
                          'profile for matching. AI email drafting may involve '
                          'a third-party provider.',
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: vm.loading ? null : vm.allowAi,
                          icon: const Icon(Icons.auto_awesome),
                          label: const Text('Allow AI matching'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (!vm.loading &&
                  vm.error == null &&
                  displayed.isEmpty &&
                  readiness?.complete == true &&
                  readiness?.aiConsent == true &&
                  !vm.loadingAll &&
                  (preview || vm.currentPage > 0))
                _notice(
                  context,
                  'No Chinese university research matches were found for this profile.',
                  icon: Icons.search_off_outlined,
                ),
              if (!preview && vm.loadingAll)
                const Padding(padding: EdgeInsets.all(14),
                  child: Center(child: CircularProgressIndicator())),
              if (!preview && vm.allError != null) ...[
                _notice(context, vm.allError!, icon: Icons.error_outline, error: true),
                Center(child: TextButton.icon(onPressed: vm.loadMore,
                  icon: const Icon(Icons.refresh), label: const Text('Retry page'))),
              ],
              if (displayed.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer
                        .withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        color: theme.colorScheme.primary,
                        size: 21,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          preview
                              ? 'Top ${displayed.length} of ${vm.totalMatches} research matches'
                              : 'Showing ${displayed.length} of ${vm.totalMatches} research matches',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                for (var index = 0; index < displayed.length; index++)
                  _university(context, displayed[index], index + 1),
                if (!preview && vm.hasMore && !vm.loadingAll) ...[
                  const SizedBox(height: 8),
                  Center(child: OutlinedButton.icon(onPressed: vm.loadMore,
                    icon: const Icon(Icons.expand_more),
                    label: Text('Load more  •  Page ${vm.currentPage + 1} of ${vm.lastPage}'))),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 5),
                Text(
                  'Scores are ranking points, not a percentage or admission probability. '
                  'Programs, supervisors and scholarship eligibility are not verified '
                  'unless explicitly marked as verified.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ],
          ),
          ),
        );
      },
    );
  }
}
