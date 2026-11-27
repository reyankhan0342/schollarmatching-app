import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../auth/views/auth_screen.dart';
import '../../outreach/repositories/outreach_repository.dart';
import '../../outreach/viewmodels/outreach_viewmodel.dart';
import '../../outreach/views/outreach_screen.dart';
import '../../discovery/viewmodels/university_viewmodel.dart';
import '../../discovery/views/university_search_screen.dart';
import '../../profile/models/profile_schemas.dart';
import '../../profile/repositories/profile_repository.dart';
import '../../profile/viewmodels/profile_viewmodel.dart';
import '../../profile/views/profile_collection_screen.dart';
import '../../profile/views/profile_form_screen.dart';
import '../../profile/views/research_profile_screen.dart';
import '../../profile/views/cv_screen.dart';
import '../../profile/views/account_settings_screen.dart';
import '../../profile/views/profile_overview_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.auth,
    required this.profile,
    required this.universities,
  });

  final AuthViewModel auth;
  final ProfileRepository profile;
  final UniversityViewModel universities;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ScrollController _scrollController = ScrollController();

  void _open(Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => screen,
      ),
    );
  }

  Future<void> _openAuth() async {
    await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => AuthScreen(vm: widget.auth),
    ));
    if (mounted) setState(() {});
  }

  Future<void> _openProtected(Widget screen) async {
    if (widget.auth.user == null) {
      await _openAuth();
      if (!mounted || widget.auth.user == null) return;
    }
    _open(screen);
  }

  List<_DashboardItem> _buildItems() {
    return [
      _DashboardItem(
        title: 'My Profile',
        subtitle: 'Personal details and research interests',
        icon: Icons.person_rounded,
        color: const Color(0xFF8B5CF6),
        secondaryColor: const Color(0xFF6D28D9),
        tag: 'PROFILE',
        onTap: () => _openProtected(
          ProfileFormScreen(
            vm: ProfileViewModel(
              widget.profile,
            ),
          ),
        ),
      ),
      _DashboardItem(
        title: 'Complete Profile', subtitle: 'All your academic records together',
        icon: Icons.fact_check_rounded, color: const Color(0xFF7C3AED),
        secondaryColor: const Color(0xFF5B21B6), tag: 'OVERVIEW',
        onTap: () => _openProtected(ProfileOverviewScreen(repository: widget.profile)),
      ),
      _DashboardItem(
        title: 'Research Profile', subtitle: 'Your interests and research goals',
        icon: Icons.science_rounded, color: const Color(0xFF4F46E5),
        secondaryColor: const Color(0xFF312E81), tag: 'RESEARCH',
        onTap: () => _openProtected(ResearchProfileScreen(repository: widget.profile)),
      ),
      _DashboardItem(
        title: 'My CV', subtitle: 'Private CV upload and download',
        icon: Icons.description_rounded, color: const Color(0xFF0891B2),
        secondaryColor: const Color(0xFF155E75), tag: 'DOCUMENTS',
        onTap: () => _openProtected(CvScreen(repository: widget.profile)),
      ),
      _DashboardItem(
        title: 'Outreach', subtitle: 'Gmail, professor emails and applications',
        icon: Icons.mark_email_read_rounded, color: const Color(0xFFDB2777),
        secondaryColor: const Color(0xFF9D174D), tag: 'CONTACT',
        onTap: () => _openProtected(OutreachScreen(
          vm: OutreachViewModel(OutreachRepository(widget.profile.api)))),
      ),
      _DashboardItem(
        title: 'Account Settings', subtitle: 'Update your name and password',
        icon: Icons.manage_accounts_rounded, color: const Color(0xFF475569),
        secondaryColor: const Color(0xFF1E293B), tag: 'SECURITY',
        onTap: () => _openProtected(AccountSettingsScreen(
          repository: widget.profile, auth: widget.auth)),
      ),
      _DashboardItem(
        title: 'Universities',
        subtitle: 'Discover universities across China',
        icon: Icons.account_balance_rounded,
        color: const Color(0xFF2563EB),
        secondaryColor: const Color(0xFF1D4ED8),
        tag: 'EXPLORE',
        onTap: () => _open(
          UniversitySearchScreen(
            vm: widget.universities,
            profileRepository: widget.profile,
          ),
        ),
      ),
      for (final schema in ProfileSchemas.all)
        _DashboardItem(
          title: schema.title,
          subtitle: _subtitleFor(schema.slug),
          icon: _iconFor(schema.slug),
          color: _colorFor(schema.slug),
          secondaryColor: _secondaryColorFor(schema.slug),
          tag: 'MANAGE',
          onTap: () => _openProtected(
            ProfileCollectionScreen(
              schema: schema,
              vm: ProfileViewModel(widget.profile),
            ),
          ),
        ),
    ];
  }

  String _subtitleFor(String slug) {
    switch (slug) {
      case 'educations':
        return 'Manage your academic qualifications';
      case 'work-experiences':
        return 'Your work and research experience';
      case 'projects':
        return 'Record practical and research projects';
      case 'publications':
        return 'Your papers and publications';
      case 'certifications':
        return 'Manage certificates and achievements';
      case 'research-proposals':
        return 'Organize your research proposals';
      default:
        return 'View and manage your information';
    }
  }

  IconData _iconFor(String slug) {
    switch (slug) {
      case 'educations':
        return Icons.school_rounded;
      case 'work-experiences':
        return Icons.work_history_rounded;
      case 'projects':
        return Icons.terminal_rounded;
      case 'publications':
        return Icons.menu_book_rounded;
      case 'certifications':
        return Icons.workspace_premium_rounded;
      case 'research-proposals':
        return Icons.science_rounded;
      default:
        return Icons.folder_open_rounded;
    }
  }

  Color _colorFor(String slug) {
    switch (slug) {
      case 'educations':
        return const Color(0xFF0EA5E9);
      case 'work-experiences':
        return const Color(0xFF10B981);
      case 'projects':
        return const Color(0xFF14B8A6);
      case 'publications':
        return const Color(0xFF6366F1);
      case 'certifications':
        return const Color(0xFFF59E0B);
      case 'research-proposals':
        return const Color(0xFFEF476F);
      default:
        return AppColors.primary;
    }
  }

  Color _secondaryColorFor(String slug) {
    switch (slug) {
      case 'educations':
        return const Color(0xFF0369A1);
      case 'work-experiences':
        return const Color(0xFF047857);
      case 'projects':
        return const Color(0xFF0F766E);
      case 'publications':
        return const Color(0xFF4338CA);
      case 'certifications':
        return const Color(0xFFD97706);
      case 'research-proposals':
        return const Color(0xFFBE185D);
      default:
        return const Color(0xFF7C3AED);
    }
  }

  Widget _header(BuildContext context) {
    final theme = Theme.of(context);
    final userName = widget.auth.user?.name.trim();

    final firstName = userName == null || userName.isEmpty
        ? 'Explorer'
        : userName.split(RegExp(r'\s+')).first;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 30),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1D4ED8),
            Color(0xFF4F46E5),
            Color(0xFF8B5CF6),
          ],
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'YOUR RESEARCH JOURNEY',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    widget.auth.user == null ? 'Guest' : 'Student',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Hello, $firstName!',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Explore Chinese universities, discover researchers, '
              'and build your academic future.',
              style: TextStyle(
                color: Color(0xFFE8E9FF),
                fontSize: 14,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 24),
            _quickExploreButton(),
          ],
        ),
      ),
    );
  }

  Widget _quickExploreButton() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _open(
          UniversitySearchScreen(
            vm: widget.universities,
            profileRepository: widget.profile,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          child: Row(
            children: [
              const Icon(
                Icons.travel_explore_rounded,
                color: Color(0xFF4F46E5),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Explore Chinese Universities',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF312E81),
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                color: Color(0xFF4F46E5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }

  Widget _animatedCard(_DashboardItem item, int index) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(item.title),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(
        milliseconds: 400 + (index * 65).clamp(0, 450),
      ),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 22 * (1 - value)),
            child: child,
          ),
        );
      },
      child: _DashboardGradientCard(item: item),
    );
  }

  Widget _cardsSection(BuildContext context) {
    final items = _buildItems();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 26, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            context,
            title: 'Your Student Workspace',
            subtitle: 'Everything you need in one place',
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;

              final columns = width < 340
                  ? 1
                  : width < 720
                      ? 2
                      : width < 1050
                          ? 3
                          : 4;

              final cardHeight = columns == 1 ? 165.0 : 205.0;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  mainAxisExtent: cardHeight,
                ),
                itemBuilder: (context, index) {
                  return _animatedCard(items[index], index);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _informationCard(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(18, 25, 18, 28),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.lightbulb_outline_rounded,
              color: Color(0xFF4F46E5),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your research workspace',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'University and researcher discovery uses OpenAlex. '
                  'Outreach requires a connected student Gmail account and '
                  'Google OAuth setup on your Laravel server.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'ScholarMatch',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          if (widget.auth.user == null)
            TextButton.icon(onPressed: _openAuth,
              icon: const Icon(Icons.login_rounded), label: const Text('Sign in')),
          if (widget.auth.user != null)
            IconButton(
              tooltip: 'Sign out',
              onPressed: () async {
                await widget.auth.logout();
                if (mounted) setState(() {});
              },
              icon: const Icon(Icons.logout_rounded),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          _header(context),
          _cardsSection(context),
          _informationCard(context),
          AppSpacing.hLg,
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}

// =============================================================
// DASHBOARD ITEM MODEL
// =============================================================

class _DashboardItem {
  const _DashboardItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.secondaryColor,
    required this.tag,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color secondaryColor;
  final String tag;
  final VoidCallback onTap;
}

// =============================================================
// CUSTOM RESPONSIVE GRADIENT CARD
// =============================================================

class _DashboardGradientCard extends StatefulWidget {
  const _DashboardGradientCard({
    required this.item,
  });

  final _DashboardItem item;

  @override
  State<_DashboardGradientCard> createState() => _DashboardGradientCardState();
}

class _DashboardGradientCardState extends State<_DashboardGradientCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    return AnimatedScale(
      scale: _pressed ? 0.96 : 1,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              item.color,
              item.secondaryColor,
            ],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: item.color.withValues(alpha: 0.20),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onHighlightChanged: (pressed) {
              if (mounted) {
                setState(() => _pressed = pressed);
              }
            },
            onTap: item.onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxHeight < 155;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: compact ? 40 : 46,
                            height: compact ? 40 : 46,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(
                                alpha: 0.20,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              item.icon,
                              color: Colors.white,
                              size: compact ? 22 : 26,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.arrow_outward_rounded,
                            color: Colors.white.withValues(alpha: 0.85),
                            size: 20,
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        item.tag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 15 : 17,
                          height: 1.14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.subtitle,
                        maxLines: compact ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
