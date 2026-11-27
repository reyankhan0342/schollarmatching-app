import 'package:flutter/material.dart';
import '../../core/theme/app_spacing.dart';

/// Reusable colorful dashboard tile with accessible foreground colors.
class FeatureCard extends StatelessWidget {
  const FeatureCard({super.key,required this.title,required this.subtitle,required this.icon,required this.tint,required this.onTap});
  final String title,subtitle;final IconData icon;final Color tint;final VoidCallback onTap;
  @override Widget build(BuildContext context) => Card(child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(AppSpacing.radiusLg),child:
    Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Container(padding:const EdgeInsets.all(11),decoration:BoxDecoration(color:tint.withValues(alpha:.13),borderRadius:BorderRadius.circular(13)),
      child:Icon(icon,color:tint,size:27)),const Spacer(),
      Text(title,maxLines:2,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
      const SizedBox(height:5),Text(subtitle,maxLines:2,overflow:TextOverflow.ellipsis,
        style:Theme.of(context).textTheme.bodySmall?.copyWith(color:Theme.of(context).colorScheme.onSurfaceVariant)),
    ]))));
}
