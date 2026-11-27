import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../models/university.dart';

class UniversityHero extends StatelessWidget {
  const UniversityHero({
    super.key,
    required this.title,
    required this.subtitle,
    this.imageUrl,
  });

  final String title, subtitle;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final image = imageUrl;
    return SizedBox(
      height: 325,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF32214C), AppColors.primary, Color(0xFFB95278)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.account_balance_outlined,
                size: 120, color: Colors.white24),
          ),
          if (image != null && image.startsWith('https://'))
            Image.network(
              image,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : const SizedBox.shrink(),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x33000000), Color(0x66000000), Color(0xEC13101E)],
                stops: [0, .40, 1],
              ),
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.17),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white38),
                  ),
                  child: const Text('CHINA  ·  UNIVERSITY PROFILE',
                      style: TextStyle(color: Colors.white, fontSize: 11,
                          fontWeight: FontWeight.w800, letterSpacing: 1)),
                ),
                const SizedBox(height: 13),
                Text(title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    )),
                const SizedBox(height: 9),
                Row(children: [
                  const Icon(Icons.location_on_outlined,
                      color: Colors.white70, size: 18),
                  const SizedBox(width: 5),
                  Expanded(child: Text(subtitle,
                      style: const TextStyle(color: Colors.white70, fontSize: 13))),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class UniversityStatCard extends StatelessWidget {
  const UniversityStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title, value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: dark ? Theme.of(context).colorScheme.surfaceContainerHigh : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(
          color: Colors.black.withValues(alpha: dark ? 0.0 : 0.045),
          blurRadius: 20,
          offset: const Offset(0, 6),
        )],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 21),
        ),
        const SizedBox(height: 12),
        Text(value, style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 3),
        Text(title, style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }
}

class UniversitySectionHeading extends StatelessWidget {
  const UniversitySectionHeading(this.title, {super.key, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 4, height: 25,
        decoration: BoxDecoration(color: AppColors.primary,
            borderRadius: BorderRadius.circular(6))),
    const SizedBox(width: 11),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800)),
      if (subtitle != null)
        Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
    ])),
    if (trailing != null) trailing!,
  ]);
}

class UniversityResearchChart extends StatelessWidget {
  const UniversityResearchChart({super.key, required this.years});
  final List<UniversityYearCount> years;

  @override
  Widget build(BuildContext context) {
    final data = years.length > 7 ? years.sublist(years.length - 7) : years;
    if (data.isEmpty) return const Text('Research trend data is unavailable.');
    final maxValue = math.max(1, data.map((e) => e.works).reduce(math.max));
    final color = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 190,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final year in data)
            Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text(_compact(year.works),
                    style: Theme.of(context).textTheme.labelSmall,
                    maxLines: 1),
                const SizedBox(height: 7),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: year.works / maxValue),
                  duration: const Duration(milliseconds: 750),
                  curve: Curves.easeOutCubic,
                  builder: (context, ratio, _) => Container(
                    height: math.max(4, 120 * ratio),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [color.withValues(alpha: .6), color],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(year.year.toString(), style: Theme.of(context).textTheme.labelSmall),
              ]),
            )),
        ],
      ),
    );
  }

  static String _compact(int value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}m';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}k';
    return '$value';
  }
}
