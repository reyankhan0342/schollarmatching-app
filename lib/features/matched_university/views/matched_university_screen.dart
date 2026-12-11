import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/widgets/scholar_cards.dart';
import '../repositories/matched_university_repository.dart';
import 'matched_researcher_screen.dart';
import '../repositories/saved_items_store.dart';

/// Matched University -> University Profile -> Student-matched researchers.
class MatchedUniversityScreen extends StatefulWidget {
  const MatchedUniversityScreen(
      {super.key,
      required this.api,
      required this.universityId,
      this.matchScore});
  final ApiClient api;
  final String universityId; // OpenAlex I... or local numeric ID
  final int? matchScore;
  @override
  State<MatchedUniversityScreen> createState() =>
      _MatchedUniversityScreenState();
}

class _MatchedUniversityScreenState extends State<MatchedUniversityScreen> {
  late final repository = MatchedUniversityRepository(widget.api);
  Map<String, dynamic>? university;
  Map<String, dynamic>? results;
  String? error;
  bool loading = true;
  bool loadingMore = false;
  bool saved = false;
  int page = 1;
  final List<Map<String, dynamic>> people = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
  List<Map<String, dynamic>> _list(dynamic value) => value is List
      ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];
  String _str(dynamic value) => value?.toString() ?? '';
  int _int(dynamic value) =>
      value is num ? value.toInt() : int.tryParse(_str(value)) ?? 0;

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final u = await repository.university(widget.universityId);
      final r = await repository.researchers(_int(u['id']));
      if (!mounted) return;
      setState(() {
        university = u;
        results = r;
        page = 1;
        people
          ..clear()
          ..addAll(_list(r['researchers']));
      });
      final exists = await SavedItemsStore(widget.api)
          .contains('university', _str(u['openalex_id']));
      if (mounted) setState(() => saved = exists);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (university == null || loadingMore || results?['has_more'] != true)
      return;
    setState(() => loadingMore = true);
    try {
      final next =
          await repository.researchers(_int(university!['id']), page: page + 1);
      if (!mounted) return;
      final seen = people.map((e) => _str(e['id'])).toSet();
      setState(() {
        page++;
        results = next;
        people.addAll(
            _list(next['researchers']).where((e) => seen.add(_str(e['id']))));
      });
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Unable to load more researchers: $e')));
    } finally {
      if (mounted) setState(() => loadingMore = false);
    }
  }

  Future<void> _website(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !['https', 'http'].contains(uri.scheme)) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open university website.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = university;
    final r = results;
    return Scaffold(
      appBar: AppBar(title: const Text('University profile')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Try again'))
                      ])))
              : u == null
                  ? const Center(child: Text('University not found.'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
                          children: [
                            Container(
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                    gradient: AppColors.gradient,
                                    borderRadius: BorderRadius.circular(25)),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.account_balance_rounded,
                                          size: 39, color: Colors.white),
                                      const SizedBox(height: 16),
                                      Text(_str(u['name']),
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 25)),
                                      const SizedBox(height: 8),
                                      Text('${_str(u['city'])}, China',
                                          style: const TextStyle(
                                              color: Colors.white70)),
                                      if (widget.matchScore != null) ...[
                                        const SizedBox(height: 15),
                                        Text(
                                            'Research match: ${widget.matchScore} points',
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w700)),
                                      ],
                                    ])),
                            const SizedBox(height: 20),
                            ScholarAnimatedCard(
                                child: Row(children: [
                              Expanded(
                                  child: _stat('Research works',
                                      _int(u['works_count']).toString())),
                              Expanded(
                                  child: _stat('Citations',
                                      _int(u['cited_by_count']).toString())),
                              Expanded(
                                  child: _stat(
                                      'Fields',
                                      _listOfStrings(u['academic_fields'])
                                          .length
                                          .toString())),
                            ])),
                            OutlinedButton.icon(
                                onPressed: () async {
                                  try {
                                    final active =
                                        await SavedItemsStore(widget.api)
                                            .toggle(
                                                type: 'university',
                                                id: _str(u['openalex_id']),
                                                name: _str(u['name']));
                                    if (mounted) setState(() => saved = active);
                                  } catch (e) {
                                    if (mounted)
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(SnackBar(
                                              content:
                                                  Text('Could not save: $e')));
                                  }
                                },
                                icon: Icon(saved
                                    ? Icons.bookmark
                                    : Icons.bookmark_border),
                                label: Text(saved
                                    ? 'Remove from shortlist'
                                    : 'Save university to shortlist')),
                            if (_str(u['homepage_url']).isNotEmpty) ...[
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                  onPressed: () =>
                                      _website(_str(u['homepage_url'])),
                                  icon: const Icon(Icons.open_in_new),
                                  label: const Text(
                                      'Official university website')),
                            ],
                            const SizedBox(height: 16),
                            const ScholarSectionTitle(
                                title: 'Research strengths',
                                icon: Icons.biotech_outlined,
                                subtitle:
                                    'OpenAlex indexed fields, not verified degree programs'),
                            Wrap(spacing: 7, runSpacing: 8, children: [
                              for (final field
                                  in _listOfStrings(u['academic_fields'])
                                      .take(12))
                                ScholarTag(field),
                            ]),
                            const SizedBox(height: 24),
                            ScholarSectionTitle(
                                title: 'Matching researchers',
                                icon: Icons.groups_outlined,
                                subtitle: r?['primary_field'] == null
                                    ? 'Complete your research profile to find matched researchers'
                                    : 'Automatically matched in ${_str(r?['primary_field'])}'),
                            if (r?['research_terms'] is List &&
                                (r!['research_terms'] as List).isNotEmpty)
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        for (final term
                                            in (r['research_terms'] as List)
                                                .take(5))
                                          ScholarTag(term.toString(),
                                              icon: Icons.check_circle_outline),
                                      ])),
                            if (people.isEmpty)
                              const ScholarAnimatedCard(
                                  child: Text(
                                      'No matching researchers were returned. Check your saved research proposal and try again.')),
                            for (var i = 0; i < people.length; i++)
                              _person(people[i], i),
                            if (r?['has_more'] == true)
                              Center(
                                  child: OutlinedButton.icon(
                                      onPressed: loadingMore ? null : _loadMore,
                                      icon: loadingMore
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2))
                                          : const Icon(Icons.expand_more),
                                      label: Text(loadingMore
                                          ? 'Loading...'
                                          : 'Load more matching researchers'))),
                            const SizedBox(height: 18),
                            Text(
                                'Research alignment is a heuristic score. Current faculty appointment, '
                                'supervisor availability and email address are not verified.',
                                style: Theme.of(context).textTheme.bodySmall),
                          ])),
    );
  }

  List<String> _listOfStrings(dynamic value) =>
      value is List ? value.map((e) => e.toString()).toList() : [];
  Widget _stat(String label, String value) => Column(children: [
        Text(value,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ]);
  Widget _person(Map<String, dynamic> p, int index) => ScholarAnimatedCard(
        index: index,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => MatchedResearcherScreen(
                repository: repository,
                id: _str(p['id']),
                universityId: _int(university!['id']),
                name: _str(p['name'])))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
                backgroundColor: AppColors.lavender,
                child: Text(_str(p['name']).isEmpty ? '?' : _str(p['name'])[0],
                    style: const TextStyle(color: AppColors.primary))),
            const SizedBox(width: 11),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(_str(p['name']),
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 3),
                  Text('${_int(p['works_count'])} indexed works',
                      style: Theme.of(context).textTheme.bodySmall),
                ])),
            Text('${_int(p['match_score'])} pts',
                style: const TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.w800)),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right),
          ]),
          const SizedBox(height: 10),
          Text(_str(p['match_reason']),
              style: Theme.of(context).textTheme.bodySmall),
          if (p['matched_terms'] is List &&
              (p['matched_terms'] as List).isNotEmpty) ...[
            const SizedBox(height: 9),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final term in (p['matched_terms'] as List).take(4))
                ScholarTag(term.toString()),
            ])
          ],
        ]),
      );
}
