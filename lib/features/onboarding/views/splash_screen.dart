import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class ScholarSplashScreen extends StatefulWidget {
  const ScholarSplashScreen({super.key});
  @override
  State<ScholarSplashScreen> createState() => _ScholarSplashScreenState();
}

class _ScholarSplashScreenState extends State<ScholarSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..forward();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: Center(
            child: FadeTransition(
                opacity:
                    CurvedAnimation(parent: controller, curve: Curves.easeIn),
                child: ScaleTransition(
                    scale: Tween<double>(begin: .84, end: 1).animate(
                        CurvedAnimation(
                            parent: controller, curve: Curves.easeOutBack)),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                          width: 106,
                          height: 106,
                          decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .15),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: Colors.white24)),
                          child: const Icon(Icons.school_rounded,
                              color: Colors.white, size: 56)),
                      const SizedBox(height: 24),
                      const Text('ScholarMatch',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 9),
                      const Text('Research. Discover. Connect.',
                          style: TextStyle(
                              color: Colors.white70, letterSpacing: .7)),
                    ])))),
      );
}
