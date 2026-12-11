import 'package:flutter/material.dart';

import '../../ai/repositories/ai_repository.dart';
import '../../ai/views/profile_setup_screen.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../discovery/viewmodels/university_viewmodel.dart';
import '../../discovery/views/university_search_screen.dart';
import '../../professor_matching/views/professor_match_screen.dart';
import '../../outreach/repositories/outreach_repository.dart';
import '../../outreach/viewmodels/outreach_viewmodel.dart';
import '../../outreach/views/outreach_screen.dart';
import '../../profile/repositories/profile_repository.dart';
import '../../profile/views/account_settings_screen.dart';
import '../../profile/views/cv_screen.dart';

/// The simplified 5-tab testing dashboard. No unrelated publication/certificate cards.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen(
      {super.key,
      required this.auth,
      required this.profile,
      required this.universities,
      this.onProfileChanged});
  final AuthViewModel auth;
  final ProfileRepository profile;
  final UniversityViewModel universities;
  final VoidCallback? onProfileChanged;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _tab = 0;
  late final OutreachViewModel _outreach;

  @override
  void initState() {
    super.initState();
    _outreach = OutreachViewModel(OutreachRepository(widget.profile.api));
  }

  Future<void> _editProfile() async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (routeContext) => ProfileSetupScreen(
        profile: widget.profile,
        ai: AiRepository(widget.profile.api),
        editing: true,
        onFinished: () => Navigator.of(routeContext).pop(),
      ),
    ));
    if (!mounted) return;
    widget.onProfileChanged?.call();
  }

  Widget _home() {
    final name = widget.auth.user?.name ?? 'Student';
    return Column(children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 25, 20, 23),
        decoration: const BoxDecoration(
          gradient:
              LinearGradient(colors: [Color(0xFF1D4ED8), Color(0xFF7C3AED)]),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(25)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('YOUR RESEARCH JOURNEY',
              style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                  letterSpacing: 1)),
          const SizedBox(height: 10),
          Text('Welcome, ${name.split(' ').first}!',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 7),
          const Text(
              'Find professors based only on your saved Research Proposal.',
              style: TextStyle(color: Colors.white, fontSize: 13)),
          const SizedBox(height: 13),
          Wrap(spacing: 10, children: [
            FilledButton.tonalIcon(
                onPressed: () => _selectTab(1),
                icon: const Icon(Icons.travel_explore_outlined),
                label: const Text('Explore')),
            FilledButton.tonalIcon(
                onPressed: _editProfile,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit profile')),
          ]),
        ]),
      ),
      Expanded(
          child: Center(
              child: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
            child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.auto_awesome, size: 44),
                  const SizedBox(height: 14),
                  Text('Find matching professors',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  const Text(
                      'Select a university and one saved Ready research proposal. '
                      'Our Laravel AI agent searches official faculty pages and checks proposal relevance.',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                      onPressed: () => _selectTab(2),
                      icon: const Icon(Icons.search),
                      label: const Text('Start AI professor search')),
                ]))),
      ))),
    ]);
  }

  void _selectTab(int index) {
    setState(() => _tab = index);
  }

  Widget _profile() {
    final user = widget.auth.user;
    return ListView(padding: const EdgeInsets.all(18), children: [
      const SizedBox(height: 12),
      CircleAvatar(
          radius: 36,
          child: Text(
              user?.name.isNotEmpty == true
                  ? user!.name.substring(0, 1).toUpperCase()
                  : 'S',
              style: const TextStyle(fontSize: 30))),
      const SizedBox(height: 13),
      Text(user?.name ?? 'Student',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge),
      Text(user?.email ?? '', textAlign: TextAlign.center),
      const SizedBox(height: 22),
      Card(
          child: Column(children: [
        ListTile(
            leading: const Icon(Icons.edit_note_rounded),
            title: const Text('Personal / Education / Proposal'),
            subtitle: const Text('Manage your saved research proposal'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _editProfile),
        const Divider(height: 1),
        ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: const Text('My CV'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => CvScreen(repository: widget.profile)));
              if (mounted) widget.onProfileChanged?.call();
            }),
        const Divider(height: 1),
        ListTile(
            leading: const Icon(Icons.science_outlined),
            title: const Text('Proposal-only professor matching'),
            subtitle: const Text(
                'Only your saved research proposal is used for professor matches.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _selectTab(2)),
      ])),
      const SizedBox(height: 14),
      Card(
          child: ListTile(
              leading: const Icon(Icons.manage_accounts_outlined),
              title: const Text('Account settings'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => AccountSettingsScreen(
                      repository: widget.profile, auth: widget.auth))))),
      const SizedBox(height: 14),
      OutlinedButton.icon(
          onPressed: widget.auth.logout,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out')),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final tabs = ['Home', 'Explore', 'AI Finder', 'Outreach', 'Profile'];
    final page = switch (_tab) {
      0 => _home(),
      1 => UniversitySearchScreen(
          vm: widget.universities, profileRepository: widget.profile),
      2 => ProfessorMatchScreen(api: widget.profile.api),
      3 => OutreachScreen(vm: _outreach),
      _ => _profile(),
    };
    return Scaffold(
      appBar: (_tab == 1 || _tab == 2 || _tab == 3)
          ? null
          : AppBar(
              title: Text(_tab == 0 ? 'ScholarMatch' : tabs[_tab]),
              actions: [
                  const SizedBox(width: 8),
                ]),
      body: page,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.search),
              selectedIcon: Icon(Icons.travel_explore),
              label: 'Explore'),
          NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome),
              label: 'AI Finder'),
          NavigationDestination(
              icon: Icon(Icons.mail_outline),
              selectedIcon: Icon(Icons.mail),
              label: 'Outreach'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile'),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _outreach.dispose();
    super.dispose();
  }
}
