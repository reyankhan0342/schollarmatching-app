import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../ai/models/ai_models.dart';
import '../../ai/repositories/ai_repository.dart';
import '../../ai/views/ai_email_composer_screen.dart';
import '../../../shared/widgets/scholar_cards.dart';
import '../repositories/matched_university_repository.dart';
import '../repositories/saved_items_store.dart';

class MatchedResearcherScreen extends StatefulWidget {
  const MatchedResearcherScreen(
      {super.key,
      required this.repository,
      required this.id,
      required this.universityId,
      required this.name});
  final MatchedUniversityRepository repository;
  final String id, name;
  final int universityId;
  @override
  State<MatchedResearcherScreen> createState() =>
      _MatchedResearcherScreenState();
}

class _MatchedResearcherScreenState extends State<MatchedResearcherScreen> {
  Map<String, dynamic>? data;
  String? error;
  bool saved = false;
  bool saving = false;
  String universityName = '';
  String universityOpenAlexId = '';
  String get bookmarkId => widget.id.split('/').last;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      data = null;
      error = null;
    });
    try {
      final item = await widget.repository
          .researcher(widget.id, universityId: widget.universityId);
      if (mounted) setState(() => data = item);
      final exists = await SavedItemsStore(widget.repository.api)
          .contains('researcher', bookmarkId);
      if (widget.universityId > 0) {
        try {
          final uni = await widget.repository
              .university(widget.universityId.toString());
          universityName = uni['name']?.toString() ?? '';
          universityOpenAlexId =
              uni['openalex_id']?.toString().split('/').last ?? '';
        } catch (_) {
          // Researcher profile remains usable even when university lookup fails.
        }
      }
      if (mounted) setState(() => saved = exists);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  String _str(dynamic v) => v?.toString() ?? '';
  int _number(dynamic v) => v is num ? v.toInt() : int.tryParse(_str(v)) ?? 0;
  Future<void> _link(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this link.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = data;
    return Scaffold(
      appBar: AppBar(title: const Text('Researcher profile')),
      body: error != null
          ? Center(
              child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(error!, textAlign: TextAlign.center),
                    const SizedBox(height: 10),
                    OutlinedButton(
                        onPressed: _load, child: const Text('Try again'))
                  ])))
          : p == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(padding: const EdgeInsets.all(20), children: [
                    const SizedBox(height: 10),
                    Center(
                        child: Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                                color: AppColors.lavender,
                                borderRadius: BorderRadius.circular(28)),
                            child: const Icon(Icons.person_search_rounded,
                                size: 48, color: AppColors.primary))),
                    const SizedBox(height: 18),
                    Text(_str(p['name']),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Text('OpenAlex research author',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                        onPressed: saving
                            ? null
                            : () async {
                                setState(() => saving = true);
                                try {
                                  final topics = p['research_topics'];
                                  final firstTopic = topics is List &&
                                          topics.isNotEmpty &&
                                          topics.first is Map
                                      ? (topics.first as Map)['name']
                                              ?.toString() ??
                                          ''
                                      : '';
                                  final active = await SavedItemsStore(
                                          widget.repository.api)
                                      .toggle(
                                          type: 'researcher',
                                          id: bookmarkId,
                                          name: _str(p['name']),
                                          university: universityName,
                                          universityOpenAlexId:
                                              universityOpenAlexId,
                                          researchTopic: firstTopic);
                                  if (mounted) setState(() => saved = active);
                                } catch (e) {
                                  if (mounted)
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                            content: Text(
                                                'Could not update favorite: $e')));
                                } finally {
                                  if (mounted) setState(() => saving = false);
                                }
                              },
                        icon: Icon(
                            saved ? Icons.favorite : Icons.favorite_border),
                        label: Text(saving
                            ? 'Updating...'
                            : saved
                                ? 'Remove from favorites'
                                : 'Save to favorites')),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () {
                        final topics = p['research_topics'];
                        final topic = topics is List &&
                                topics.isNotEmpty &&
                                topics.first is Map
                            ? (topics.first as Map)['name']?.toString() ?? ''
                            : '';
                        final researcherId = widget.id.split('/').last;
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => AiEmailComposerScreen(
                            ai: AiRepository(widget.repository.api),
                            researcher: AiResearcher(
                              id: researcherId,
                              name: _str(p['name']).isEmpty
                                  ? widget.name
                                  : _str(p['name']),
                              score: 0,
                              reason: topic,
                              papers: const [],
                            ),
                            university: AiUniversity(
                              id: universityOpenAlexId,
                              name: universityName.isEmpty
                                  ? 'Selected university'
                                  : universityName,
                              score: 0,
                              reason: '',
                              researchers: const [],
                              evidence: const [],
                            ),
                          ),
                        ));
                      },
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: const Text('Write AI Email'),
                    ),
                    const SizedBox(height: 22),
                    ScholarAnimatedCard(
                        child: Row(children: [
                      Expanded(
                          child: Column(children: [
                        Text('${_number(p['works_count'])}',
                            style: Theme.of(context).textTheme.titleLarge),
                        const Text('Research works')
                      ])),
                      Expanded(
                          child: Column(children: [
                        Text('${_number(p['cited_by_count'])}',
                            style: Theme.of(context).textTheme.titleLarge),
                        const Text('Citations')
                      ])),
                    ])),
                    const SizedBox(height: 8),
                    const ScholarSectionTitle(
                        title: 'Research topics', icon: Icons.science_outlined),
                    if (p['research_topics'] is List)
                      for (var i = 0;
                          i < (p['research_topics'] as List).length;
                          i++)
                        Builder(builder: (_) {
                          final t = (p['research_topics'] as List)[i];
                          if (t is! Map) return const SizedBox.shrink();
                          return ScholarAnimatedCard(
                              index: i,
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_str(t['name']),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall),
                                    const SizedBox(height: 6),
                                    Text(
                                        '${_str(t['field'])} · ${_str(t['subfield'])}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall),
                                  ]));
                        }),
                    if (_str(p['orcid']).isNotEmpty) ...[
                      const ScholarSectionTitle(
                          title: 'Public researcher identifiers',
                          icon: Icons.link),
                      OutlinedButton.icon(
                          onPressed: () => _link(_str(p['orcid'])),
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('View ORCID profile')),
                    ],
                    if (p['last_known_institutions'] is List) ...[
                      const ScholarSectionTitle(
                          title: 'Indexed affiliations',
                          icon: Icons.apartment_outlined),
                      for (final row
                          in (p['last_known_institutions'] as List).take(8))
                        if (row is Map)
                          ListTile(
                              dense: true,
                              leading: const Icon(Icons.business_outlined),
                              title: Text(_str(row['institution_name'])),
                              subtitle: Text(_str(row['country_code']))),
                    ],
                    const SizedBox(height: 12),
                    const ScholarAnimatedCard(
                        child: Text(
                            'University affiliation is based on OpenAlex records. '
                            'This profile does not verify current employment, supervision availability, '
                            'or a contact email. Do not send outreach without confirming a valid address.')),
                  ])),
    );
  }
}
