import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class ScholarOnboardingScreen extends StatefulWidget {
  const ScholarOnboardingScreen({super.key, required this.onFinished});
  final VoidCallback onFinished;
  @override
  State<ScholarOnboardingScreen> createState() =>
      _ScholarOnboardingScreenState();
}

class _ScholarOnboardingScreenState extends State<ScholarOnboardingScreen> {
  final pages = const [
    (
      Icons.school_outlined,
      'Find your university',
      'Discover Chinese universities with research aligned to your academic goals.'
    ),
    (
      Icons.science_outlined,
      'Meet matching researchers',
      'Explore research authors connected to your chosen university and specialization.'
    ),
    (
      Icons.mark_email_read_outlined,
      'Reach out confidently',
      'Prepare a personalized draft, review it, and connect your Gmail when ready.'
    ),
  ];
  final controller = PageController();
  int index = 0;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final page = pages[index];
    return Scaffold(
        body: SafeArea(
            child: Padding(
                padding: const EdgeInsets.all(26),
                child: Column(children: [
                  Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                          onPressed: widget.onFinished,
                          child: const Text('Skip'))),
                  Expanded(
                      child: PageView(
                          controller: controller,
                          onPageChanged: (i) => setState(() => index = i),
                          children: [
                        for (final p in pages)
                          Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                    width: 180,
                                    height: 180,
                                    decoration: BoxDecoration(
                                        gradient: AppColors.gradient,
                                        borderRadius:
                                            BorderRadius.circular(48)),
                                    child: Icon(p.$1,
                                        color: Colors.white, size: 82)),
                                const SizedBox(height: 38),
                                Text(p.$2,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium),
                                const SizedBox(height: 15),
                                Text(p.$3,
                                    textAlign: TextAlign.center,
                                    style:
                                        Theme.of(context).textTheme.bodyLarge),
                              ])
                      ])),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var i = 0; i < pages.length; i++)
                      AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          margin: const EdgeInsets.all(4),
                          width: i == index ? 28 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                              color: i == index
                                  ? AppColors.primary
                                  : AppColors.border,
                              borderRadius: BorderRadius.circular(10)))
                  ]),
                  const SizedBox(height: 24),
                  SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                          onPressed: index == pages.length - 1
                              ? widget.onFinished
                              : () => controller.nextPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut),
                          icon: Icon(index == pages.length - 1
                              ? Icons.check
                              : Icons.arrow_forward),
                          label: Text(index == pages.length - 1
                              ? 'Get started'
                              : 'Continue'))),
                  const SizedBox(height: 12),
                ]))));
  }
}
