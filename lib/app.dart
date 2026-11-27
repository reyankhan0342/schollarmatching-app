import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';

import 'features/auth/viewmodels/auth_viewmodel.dart';
import 'features/auth/views/auth_screen.dart';
import 'features/dashboard/views/dashboard_screen.dart';
import 'features/discovery/viewmodels/university_viewmodel.dart';
import 'features/profile/repositories/profile_repository.dart';

class ScholarMatchApp extends StatefulWidget {
  const ScholarMatchApp({
    super.key,
    required this.auth,
    required this.profile,
    required this.universities,
  });

  final AuthViewModel auth;
  final ProfileRepository profile;
  final UniversityViewModel universities;

  @override
  State<ScholarMatchApp> createState() => _ScholarMatchAppState();
}

class _ScholarMatchAppState extends State<ScholarMatchApp> {
  @override
  void initState() {
    super.initState();

    widget.auth.addListener(_onAuthChanged);

    // Restore any existing Laravel Sanctum session.
    // Guest users can still access the Dashboard.
    widget.auth.restore();
  }

  void _onAuthChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ScholarMatch',
      debugShowCheckedModeBanner: false,

      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,

      // Always open Dashboard instead of Login.
      home: DashboardScreen(
        auth: widget.auth,
        profile: widget.profile,
        universities: widget.universities,
      ),
    );
  }

  @override
  void dispose() {
    widget.auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
