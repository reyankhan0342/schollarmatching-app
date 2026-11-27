import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../profile/repositories/profile_repository.dart';
import '../models/university.dart';
import '../viewmodels/university_viewmodel.dart';
import 'university_detail_screen.dart';

/// Modern China-only university listing, opening full native university profiles.
class UniversitySearchScreen extends StatefulWidget {
  const UniversitySearchScreen({
    super.key,
    required this.vm,
    this.profileRepository,
  });

  final UniversityViewModel vm;
  final ProfileRepository? profileRepository;

  @override
  State<UniversitySearchScreen> createState() => _UniversitySearchScreenState();
}

class _UniversitySearchScreenState extends State<UniversitySearchScreen> {
  final query = TextEditingController();
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    widget.vm.addListener(_refresh);
    scroll.addListener(_paginate);
    widget.vm.search('');
  }

  void _refresh() { if (mounted) setState(() {}); }

  void _paginate() {
    if (scroll.hasClients && scroll.position.extentAfter < 500 && widget.vm.hasMore) {
      widget.vm.loadMore();
    }
  }

  void _open(University university) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => UniversityDetailScreen(
        id: university.id,
        repository: widget.vm.repository,
        profileRepository: widget.profileRepository,
      ),
    ));
  }

  Widget _universityCard(University university, int index) {
    final colors = [AppColors.sky, AppColors.lavender, AppColors.mint, AppColors.peach];
    final iconColors = [AppColors.blue, AppColors.violet, AppColors.teal, AppColors.primary];
    final dark = Theme.of(context).brightness == Brightness.dark;
    return TweenAnimationBuilder<double>(
      key: ValueKey(university.id),
      duration: Duration(milliseconds: 300 + (index % 6) * 65),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: 1),
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, (1 - progress) * 18),
          child: child,
        ),
      ),
      child: Card(
        margin: const EdgeInsets.only(bottom: 13),
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _open(university),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: dark ? iconColors[index % iconColors.length].withValues(alpha: .18)
                      : colors[index % colors.length],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.account_balance_rounded,
                    color: iconColors[index % iconColors.length]),
              ),
              const SizedBox(width: 13),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(university.name,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 7),
                  Row(children: [
                    Icon(Icons.location_on_outlined, size: 15,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Expanded(child: Text(university.city.isEmpty
                        ? 'China' : '${university.city}, China',
                        style: Theme.of(context).textTheme.bodySmall)),
                  ]),
                  const SizedBox(height: 9),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    _pill(Icons.menu_book_outlined,
                        '${university.worksCount} works'),
                    if (university.topics.isNotEmpty)
                      _pill(Icons.science_outlined, university.topics.first),
                  ]),
                ],
              )),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _pill(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: .07),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 5),
      ConstrainedBox(constraints: const BoxConstraints(maxWidth: 145),
        child: Text(label, overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall)),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    return Scaffold(
      appBar: AppBar(title: const Text('Universities in China')),
      body: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(21, 25, 21, 27),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(27)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.travel_explore_rounded, color: Colors.white70, size: 21),
              SizedBox(width: 8),
              Text('CHINA DISCOVERY', style: TextStyle(color: Colors.white70,
                  letterSpacing: 1.4, fontWeight: FontWeight.w700, fontSize: 12)),
            ]),
            const SizedBox(height: 11),
            const Text('Find your future university',
                style: TextStyle(color: Colors.white, fontSize: 26,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 7),
            const Text('Explore research universities and connect with researchers.',
                style: TextStyle(color: Colors.white70, height: 1.5)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: TextField(
                controller: query,
                textInputAction: TextInputAction.search,
                onSubmitted: vm.search,
                decoration: const InputDecoration(
                  hintText: 'Search university name',
                  prefixIcon: Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Colors.white,
                ),
              )),
              const SizedBox(width: 9),
              IconButton.filled(
                onPressed: () => vm.search(query.text),
                icon: const Icon(Icons.arrow_forward_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primary,
                ),
              ),
            ]),
          ]),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
          child: Row(children: [
            const Icon(Icons.verified_outlined, size: 18, color: AppColors.teal),
            const SizedBox(width: 7),
            const Text('China only', style: TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text('${vm.items.length} / ${vm.total}',
                style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        if (vm.loading) const LinearProgressIndicator(minHeight: 3),
        Expanded(child: RefreshIndicator(
          onRefresh: () => vm.search(query.text),
          child: ListView(
            controller: scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppSpacing.page,
            children: [
              if (vm.error != null)
                Padding(padding: const EdgeInsets.only(bottom: 12),
                  child: Text(vm.error!, style: TextStyle(
                      color: Theme.of(context).colorScheme.error))),
              if (!vm.loading && vm.items.isEmpty)
                const Padding(padding: EdgeInsets.all(32),
                  child: Center(child: Text('No universities found. Try another name.'))),
              for (var i = 0; i < vm.items.length; i++)
                _universityCard(vm.items[i], i),
              if (vm.loadingMore)
                const Padding(padding: EdgeInsets.all(18),
                    child: Center(child: CircularProgressIndicator())),
              if (vm.hasMore)
                Center(child: TextButton.icon(
                  onPressed: vm.loadMore,
                  icon: const Icon(Icons.expand_more_rounded),
                  label: const Text('Load more universities'),
                )),
            ],
          ),
        )),
      ]),
    );
  }

  @override
  void dispose() {
    widget.vm.removeListener(_refresh);
    scroll.removeListener(_paginate);
    scroll.dispose();
    query.dispose();
    super.dispose();
  }
}
