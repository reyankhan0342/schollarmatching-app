import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/scholar_cards.dart';
import '../repositories/matched_university_repository.dart';
import '../repositories/saved_items_store.dart';
import 'matched_researcher_screen.dart';
import 'matched_university_screen.dart';

/// Research shortlist: device-local universities and MySQL-backed professors.
/// Both lists refresh after returning from a profile or removing a bookmark.
class SavedItemsScreen extends StatefulWidget {
  const SavedItemsScreen({super.key, required this.api, this.embedded = false});

  final ApiClient api;
  final bool embedded;

  @override
  State<SavedItemsScreen> createState() => _SavedItemsScreenState();
}

class _SavedItemsScreenState extends State<SavedItemsScreen> {
  late final SavedItemsStore _store = SavedItemsStore(widget.api);
  List<Map<String, dynamic>> _records = [];
  bool _loading = true;
  bool _removing = false;
  String? _error;
  int _section = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _store.list();
      if (mounted) setState(() => _records = items);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _string(Object? value) => value?.toString() ?? '';

  Future<void> _remove(Map<String, dynamic> item) async {
    if (_removing) return;
    setState(() => _removing = true);
    try {
      final id = _string(item['id']);
      final type = _string(item['type']);
      await _store.toggle(
        type: type,
        id: id,
        name: _string(item['name']),
        university: _string(item['university']),
        universityOpenAlexId: _string(item['university_openalex_id']),
      );
      if (mounted) {
        setState(() {
          _records.removeWhere(
              (entry) => entry['type'] == type && entry['id'] == id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Removed from saved items.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not remove item: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  Future<void> _open(Map<String, dynamic> item) async {
    final repository = MatchedUniversityRepository(widget.api);
    final id = _string(item['id']);
    if (item['type'] == 'university') {
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => MatchedUniversityScreen(
          api: widget.api,
          universityId: id,
        ),
      ));
    } else {
      var universityId = 0;
      final universityOpenAlexId = _string(item['university_openalex_id']);
      if (universityOpenAlexId.isNotEmpty) {
        try {
          final university = await repository.university(universityOpenAlexId);
          final raw = university['id'];
          universityId =
              raw is num ? raw.toInt() : int.tryParse(_string(raw)) ?? 0;
        } catch (_) {
          // The profile can open without a university context.
        }
      }
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => MatchedResearcherScreen(
          repository: repository,
          id: id,
          universityId: universityId,
          name: _string(item['name']),
        ),
      ));
    }
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final universities =
        _records.where((e) => e['type'] == 'university').toList();
    final researchers =
        _records.where((e) => e['type'] == 'researcher').toList();
    final current = _section == 0 ? universities : researchers;

    final content = Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 19),
          decoration: const BoxDecoration(
            gradient: AppColors.gradient,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('MY RESEARCH SHORTLIST',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1)),
              const SizedBox(height: 8),
              const Text('Saved Universities & Professors',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                  '${universities.length} universities  ·  '
                  '${researchers.length} professors',
                  style: const TextStyle(color: Colors.white70)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 9),
          child: Row(children: [
            Expanded(
                child: _categoryButton(
                    label: 'Universities',
                    count: universities.length,
                    icon: Icons.account_balance_outlined,
                    index: 0)),
            const SizedBox(width: 10),
            Expanded(
                child: _categoryButton(
                    label: 'Professors',
                    count: researchers.length,
                    icon: Icons.people_alt_outlined,
                    index: 1)),
          ]),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                    children: [
                      if (_error != null) ...[
                        ScholarAnimatedCard(
                            child: Column(children: [
                          Text(_error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error)),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                              onPressed: _load,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Retry')),
                        ])),
                        const SizedBox(height: 10),
                      ],
                      if (_section == 0)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text(
                              'University bookmarks are saved on this device.'),
                        )
                      else
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text(
                              'Professor favorites are synced with your ScholarMatch account.'),
                        ),
                      if (current.isEmpty && _error == null)
                        ScholarAnimatedCard(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            child: Column(children: [
                              Icon(
                                  _section == 0
                                      ? Icons.school_outlined
                                      : Icons.favorite_border,
                                  size: 44,
                                  color: AppColors.primary),
                              const SizedBox(height: 12),
                              Text(
                                  _section == 0
                                      ? 'No universities saved yet'
                                      : 'No professors saved yet',
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 6),
                              Text(
                                  _section == 0
                                      ? 'Open a university profile and select Save university.'
                                      : 'Open a researcher profile and select Save to favorites.',
                                  textAlign: TextAlign.center),
                            ]),
                          ),
                        ),
                      for (var i = 0; i < current.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _itemCard(current[i], i),
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );

    return widget.embedded
        ? content
        : Scaffold(
            appBar: AppBar(title: const Text('Saved Items')),
            body: content,
          );
  }

  Widget _categoryButton(
      {required String label,
      required int count,
      required IconData icon,
      required int index}) {
    final active = _section == index;
    final color = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: () => setState(() => _section = index),
      icon: Icon(icon, size: 17),
      label:
          Text('$label ($count)', maxLines: 1, overflow: TextOverflow.ellipsis),
      style: OutlinedButton.styleFrom(
        foregroundColor: active ? color.onPrimary : color.onSurface,
        backgroundColor: active ? color.primary : color.surface,
        side: BorderSide(color: active ? color.primary : color.outlineVariant),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 13),
      ),
    );
  }

  Widget _itemCard(Map<String, dynamic> item, int index) {
    final isUniversity = item['type'] == 'university';
    final title = _string(item['name']);
    final subtitle = isUniversity
        ? 'Saved university · Tap to explore'
        : [
            _string(item['university']),
            _string(item['research_topic']),
          ].where((s) => s.isNotEmpty).join(' · ');

    return ScholarAnimatedCard(
      index: index,
      child: Row(children: [
        CircleAvatar(
          backgroundColor: AppColors.lavender,
          child: Icon(
              isUniversity
                  ? Icons.account_balance_outlined
                  : Icons.person_outline,
              color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
            child: InkWell(
          onTap: () => _open(item),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                const Text('View details',
                    style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12)),
              ],
            ),
          ),
        )),
        IconButton(
          tooltip: 'Remove from saved items',
          onPressed: _removing ? null : () => _remove(item),
          icon: const Icon(Icons.bookmark_remove_outlined),
        ),
      ]),
    );
  }
}
