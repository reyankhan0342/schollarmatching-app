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

    // Restore authentication after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.auth.restore();
      }
    });
  }

  Widget _buildCurrentScreen() {
    // Display loading while checking saved authentication.
    if (widget.auth.restoring) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // No authenticated user means Sign In screen.
    if (!widget.auth.authenticated) {
      return AuthScreen(
        vm: widget.auth,
      );
    }

    // Authenticated users can access the dashboard.
    return DashboardScreen(
      auth: widget.auth,
      profile: widget.profile,
      universities: widget.universities,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.auth,
      builder: (context, child) {
        final isAuthenticated = widget.auth.authenticated;

        return MaterialApp(
          // Reset navigation when authentication changes.
          // This prevents returning to protected screens
          // using the Android back button after logout.
          key: ValueKey(
            isAuthenticated ? 'authenticated-session' : 'guest-session',
          ),

          title: 'ScholarMatch',

          debugShowCheckedModeBanner: false,

          theme: AppTheme.light(),

          darkTheme: AppTheme.dark(),

          themeMode: ThemeMode.system,

          home: _buildCurrentScreen(),
        );
      },
    );
  }
}
