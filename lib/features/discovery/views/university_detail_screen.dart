import 'package:flutter/material.dart';
import 'package:scholar_match_app/features/discovery/customwidgets/university_profile_widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../profile/repositories/profile_repository.dart';
import '../models/university.dart';
import '../models/university_media.dart';
import '../repositories/university_repository.dart';
import '../repositories/university_media_repository.dart';
import '../viewmodels/university_detail_viewmodel.dart';
import 'professor_directory_screen.dart';
import '../models/research_area.dart';
import '../repositories/research_area_repository.dart';
import 'research_area_directory_screen.dart';

/// Full in-app university profile. Does not use a WebView.
class UniversityDetailScreen extends StatefulWidget {
  const UniversityDetailScreen({
    super.key,
    required this.id,
    required this.repository,
    this.profileRepository,
  });

  final String id;
  final UniversityRepository repository;
  final ProfileRepository? profileRepository;

  @override
  State<UniversityDetailScreen> createState() => _UniversityDetailScreenState();
}

class _UniversityDetailScreenState extends State<UniversityDetailScreen> {
  late final UniversityDetailViewModel vm;
  bool expandedDescription = false;

  @override
  void initState() {
    super.initState();
    vm = UniversityDetailViewModel(
      repository: widget.repository,
      mediaRepository: UniversityMediaRepository(),
    );
    vm.addListener(_refresh);
    vm.load(widget.id);
  }

  void _refresh() { if (mounted) setState(() {}); }

  void _openResearchers(University university) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ProfessorDirectoryScreen(
        university: university,
        profileRepository: widget.profileRepository,
      ),
    ));
  }

  String _number(int n) {
    final digits = n.toString();
    return digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',',
    );
  }

  Widget _surface({required Widget child, EdgeInsets? padding}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: dark ? Theme.of(context).colorScheme.surfaceContainerHigh : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: dark ? const [] : [BoxShadow(
          color: Colors.black.withValues(alpha: .045),
          blurRadius: 18,
          offset: const Offset(0, 5),
        )],
      ),
      child: child,
    );
  }

  Widget _fact(IconData icon, String label, String value) =>
      Padding(padding: const EdgeInsets.only(bottom: 15),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 21, color: AppColors.violet),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 3),
            SelectableText(value, style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
          ])),
        ]),
      );

  Widget _overview(University u, UniversityMedia media) {
    final description = media.summary.trim();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const UniversitySectionHeading('About the university',
          subtitle: 'Institution overview and research profile'),
      const SizedBox(height: 14),
      _surface(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (media.shortDescription.isNotEmpty) ...[
          Text(media.shortDescription, style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
          const SizedBox(height: 9),
        ],
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: Text(
            description.isEmpty
                ? 'This institution is indexed in OpenAlex. A verified narrative '
                    'description is not available from its linked Wikipedia page. '
                    'Explore its research areas and indexed publications below.'
                : description,
            maxLines: expandedDescription || description.isEmpty ? null : 5,
            overflow: expandedDescription ? TextOverflow.visible : TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.65),
          ),
        ),
        if (description.length > 280)
          TextButton.icon(
            onPressed: () => setState(() => expandedDescription = !expandedDescription),
            icon: Icon(expandedDescription ? Icons.expand_less : Icons.expand_more),
            label: Text(expandedDescription ? 'Read less' : 'Read full overview'),
          ),
        if (media.sourceUrl != null) ...[
          const SizedBox(height: 7),
          Text('Overview source: Wikipedia · CC BY-SA',
              style: Theme.of(context).textTheme.labelSmall),
          SelectableText(media.sourceUrl!,
              style: Theme.of(context).textTheme.labelSmall),
        ],
      ])),
    ]);
  }

  Widget _gallery(UniversityMedia media) {
    if (media.gallery.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const UniversitySectionHeading('Photo gallery',
          subtitle: 'Wikimedia Commons images, not verified campus-only photos'),
      const SizedBox(height: 14),
      SizedBox(height: 185, child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: media.gallery.length,
        separatorBuilder: (_, __) => const SizedBox(width: 11),
        itemBuilder: (context, index) {
          final item = media.gallery[index];
          return GestureDetector(
            onTap: () => _showImage(item),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                width: 245,
                child: Stack(fit: StackFit.expand, children: [
                  Image.network(item.url, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const ColoredBox(
                      color: AppColors.lavender,
                      child: Icon(Icons.broken_image_outlined, size: 36))),
                  const Align(alignment: Alignment.bottomCenter,
                    child: SizedBox(height: 55, child: DecoratedBox(
                      decoration: BoxDecoration(gradient: LinearGradient(
                        colors: [Colors.transparent, Colors.black87],
                        begin: Alignment.topCenter, end: Alignment.bottomCenter))))),
                  Positioned(left: 11, right: 11, bottom: 9,
                    child: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 12,
                            fontWeight: FontWeight.w600))),
                ]),
              ),
            ),
          );
        },
      )),
    ]);
  }

  void _showImage(UniversityImage item) {
    showDialog<void>(context: context, builder: (context) => Dialog(
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Image.network(item.url, height: 280, fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const SizedBox(height: 120,
              child: Icon(Icons.broken_image_outlined))),
          Padding(padding: const EdgeInsets.all(17), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (item.license.isNotEmpty) Text('License: ${item.license}'),
              if (item.artist.isNotEmpty) const Text(
                'Creator information is available on the Wikimedia file page.'),
              const SizedBox(height: 8),
              const Text('Source and attribution:'),
              SelectableText(item.descriptionUrl,
                style: Theme.of(context).textTheme.bodySmall),
              Align(alignment: Alignment.centerRight, child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              )),
            ],
          )),
        ],
      )),
    ));
  }

  Widget _details(University u, UniversityMedia media) {
    final city = u.city.isNotEmpty ? u.city : 'City not available';
    final region = u.region.isNotEmpty ? u.region : 'Province not available';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const UniversitySectionHeading('University information'),
      const SizedBox(height: 14),
      _surface(child: Column(children: [
        _fact(Icons.location_city_outlined, 'City and province', '$city, $region, China'),
        _fact(Icons.account_balance_outlined, 'Institution type',
            u.type.isEmpty ? 'Not specified' : u.type),
        if (media.foundedYear != null)
          _fact(Icons.event_outlined, 'Established (Wikidata)', '${media.foundedYear}'),
        if (u.website != null)
          _fact(Icons.public_outlined, 'Official website (OpenAlex)', u.website!),
        if (u.ror != null)
          _fact(Icons.verified_outlined, 'ROR institution identifier', u.ror!),
        if (u.latitude != null && u.longitude != null)
          _fact(Icons.place_outlined, 'Location coordinates',
              '${u.latitude!.toStringAsFixed(4)}, ${u.longitude!.toStringAsFixed(4)}'),
        const Text('Admissions, faculty employment, student numbers and fees are '
            'not verified by OpenAlex. Check official university information before applying.'),
      ])),
    ]);
  }

  Widget _facultyAreas(University university) {
    final areas = const ResearchAreaRepository().forUniversity(university);
    if (areas.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const UniversitySectionHeading('Faculty / Departments',
              subtitle: 'Research-area groups from OpenAlex topics'),
          const SizedBox(height: 12),
          _surface(child: const Text(
            'OpenAlex has no research topics available for this institution. '
            'Official faculty and department directories are not provided '
            'by this data source. You can still explore its indexed researchers.',
          )),
        ],
      );
    }
    final colors = [AppColors.sky, AppColors.lavender, AppColors.mint];
    final icons = [Icons.computer_outlined, Icons.biotech_outlined,
        Icons.science_outlined, Icons.school_outlined];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const UniversitySectionHeading('Faculty / Departments',
          subtitle: 'Research-area groups from OpenAlex topics'),
      const SizedBox(height: 9),
      Text('These are subject-based research groups, not verified official '
          'university departments. Select a group to find associated authors.',
          style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 14),
      for (final area in areas)
        Padding(
          padding: const EdgeInsets.only(bottom: 11),
          child: TweenAnimationBuilder<double>(
            duration: Duration(milliseconds: 260 + area.index * 45),
            tween: Tween(begin: 0.94, end: 1),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) => Transform.scale(
              scale: value, child: child),
            child: Card(
              margin: EdgeInsets.zero,
              elevation: 1,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(19)),
              child: InkWell(
                borderRadius: BorderRadius.circular(19),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ResearchAreaDirectoryScreen(
                    university: university,
                    area: area,
                    profileRepository: widget.profileRepository,
                  ),
                )),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Row(children: [
                    Container(
                      width: 54, height: 54,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        color: colors[area.index % colors.length],
                      ),
                      child: Icon(icons[area.index % icons.length],
                          color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(area.name, maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('Explore research authors',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    )),
                    const Icon(Icons.chevron_right),
                  ]),
                ),
              ),
            ),
          ),
        ),
    ]);
  }

  Widget _research(University u) => Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      const UniversitySectionHeading('Research strengths',
          subtitle: 'OpenAlex institution research topics'),
      const SizedBox(height: 14),
      _surface(child: u.topics.isEmpty
          ? const Text('Research topics are not available for this institution.')
          : Wrap(spacing: 8, runSpacing: 9, children: [
              for (var i = 0; i < u.topics.length; i++)
                Chip(
                  avatar: Icon(i.isEven ? Icons.science_outlined : Icons.auto_awesome_outlined,
                      size: 16, color: i.isEven ? AppColors.blue : AppColors.violet),
                  label: Text(u.topics[i]),
                  backgroundColor: i.isEven ? AppColors.sky : AppColors.lavender,
                  labelStyle: const TextStyle(color: AppColors.text,
                      fontWeight: FontWeight.w600),
                  side: BorderSide.none,
                ),
            ])),
      const SizedBox(height: 25),
      const UniversitySectionHeading('Research activity',
          subtitle: 'Indexed scholarly works per year'),
      const SizedBox(height: 14),
      _surface(child: UniversityResearchChart(years: u.countsByYear)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final university = vm.university;
    final media = vm.media;
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).scaffoldBackgroundColor : AppColors.background,
      appBar: AppBar(
        title: const Text('University profile'),
        actions: [IconButton(
          tooltip: 'Refresh profile',
          onPressed: vm.loading ? null : () => vm.load(widget.id),
          icon: const Icon(Icons.refresh_rounded),
        )],
      ),
      body: vm.loading && university == null
          ? const Center(child: CircularProgressIndicator())
          : university == null
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(25),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.wifi_off_outlined, size: 48),
                    const SizedBox(height: 14),
                    Text(vm.error ?? 'University not found', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: () => vm.load(widget.id),
                        child: const Text('Retry')),
                  ]),
                ))
              : RefreshIndicator(
                  onRefresh: () => vm.load(widget.id),
                  child: ListView(children: [
                    UniversityHero(
                      title: university.name,
                      subtitle: [university.city, university.region, 'China']
                          .where((e) => e.isNotEmpty).join(' · '),
                      imageUrl: media.heroImage,
                    ),
                    if (vm.enriching) const LinearProgressIndicator(minHeight: 3),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: UniversityStatCard(
                            title: 'Publications', value: _number(university.worksCount),
                            icon: Icons.menu_book_outlined, color: AppColors.blue)),
                          const SizedBox(width: 10),
                          Expanded(child: UniversityStatCard(
                            title: 'Citations', value: _number(university.citedByCount),
                            icon: Icons.format_quote_rounded, color: AppColors.violet)),
                        ]),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(child: UniversityStatCard(
                            title: 'H-index', value: university.hIndex?.toString() ?? 'N/A',
                            icon: Icons.insights_outlined, color: AppColors.teal)),
                          const SizedBox(width: 10),
                          Expanded(child: UniversityStatCard(
                            title: 'Founded', value: media.foundedYear?.toString() ?? 'N/A',
                            icon: Icons.history_edu_outlined, color: AppColors.amber)),
                        ]),
                        const SizedBox(height: 28),
                        _overview(university, media),
                        const SizedBox(height: 25),
                        _details(university, media),
                        const SizedBox(height: 25),
                        _facultyAreas(university),
                        const SizedBox(height: 25),
                        _research(university),
                        if (media.gallery.isNotEmpty) ...[
                          const SizedBox(height: 25),
                          _gallery(media),
                        ],
                        const SizedBox(height: 28),
                        const UniversitySectionHeading('Find your research supervisor',
                            subtitle: 'Explore researchers associated with this university'),
                        const SizedBox(height: 14),
                        _surface(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Compare scholarly research topics with your academic '
                                'interests. OpenAlex does not verify professor rank or '
                                'current supervision availability.'),
                            const SizedBox(height: 16),
                            SizedBox(width: double.infinity, child: FilledButton.icon(
                              onPressed: () => _openResearchers(university),
                              icon: const Icon(Icons.groups_rounded),
                              label: const Text('Explore university researchers'),
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 15),
                              ),
                            )),
                          ],
                        )),
                        const SizedBox(height: 17),
                        Center(child: Text(
                          'Research data: OpenAlex · Text: Wikipedia · Images: Wikimedia Commons',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        )),
                      ]),
                    ),
                  ]),
                ),
    );
  }

  @override
  void dispose() {
    vm.removeListener(_refresh);
    vm.dispose();
    super.dispose();
  }
}
