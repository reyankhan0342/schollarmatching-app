import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Entry animation and a consistent tactile card surface.
class ScholarAnimatedCard extends StatelessWidget {
  const ScholarAnimatedCard(
      {super.key,
      required this.child,
      this.onTap,
      this.index = 0,
      this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final VoidCallback? onTap;
  final int index;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 320 + (index % 6) * 65),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: 1),
      builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(
              offset: Offset(0, 16 * (1 - t)), child: child)),
      child: Card(
          clipBehavior: Clip.antiAlias,
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
              onTap: onTap, child: Padding(padding: padding, child: child))),
    );
  }
}

class ScholarSectionTitle extends StatelessWidget {
  const ScholarSectionTitle(
      {super.key, required this.title, this.subtitle, this.icon});
  final String title;
  final String? subtitle;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12, top: 8),
        child: Row(children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 9)
          ],
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(subtitle!, style: Theme.of(context).textTheme.bodySmall)
                ],
              ])),
        ]),
      );
}

class ScholarTag extends StatelessWidget {
  const ScholarTag(this.label, {super.key, this.icon});
  final String label;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
            color: Theme.of(context)
                .colorScheme
                .primaryContainer
                .withValues(alpha: .55),
            borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14), const SizedBox(width: 5)],
          Flexible(
              child:
                  Text(label, style: Theme.of(context).textTheme.labelSmall)),
        ]),
      );
}
