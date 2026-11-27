import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Brand gradient header used across major student screens.
class GradientHeader extends StatelessWidget {
  const GradientHeader({super.key,required this.title,required this.subtitle,this.icon=Icons.school_outlined});
  final String title,subtitle;final IconData icon;
  @override Widget build(BuildContext context) => Container(
    width:double.infinity,padding:const EdgeInsets.fromLTRB(22,26,22,28),
    decoration:const BoxDecoration(gradient:AppColors.gradient,borderRadius:BorderRadius.vertical(bottom:Radius.circular(28))),
    child: Row(children:[Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white24,borderRadius:BorderRadius.circular(17)),
      child:Icon(icon,color:Colors.white,size:28)),const SizedBox(width:16),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:Theme.of(context).textTheme.titleLarge?.copyWith(color:Colors.white,fontWeight:FontWeight.w800)),
      const SizedBox(height:5),Text(subtitle,style:const TextStyle(color:Colors.white70),maxLines:3)]))]));
}
