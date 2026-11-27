import 'package:flutter/material.dart';
import 'package:scholar_match_app/features/dashboard/services/research_match_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/gradient_header.dart';
import '../models/professor.dart';
import '../models/university.dart';
import '../repositories/professor_repository.dart';
import '../../profile/repositories/profile_repository.dart';
import '../../outreach/repositories/outreach_repository.dart';
import '../../outreach/viewmodels/outreach_viewmodel.dart';
import '../../outreach/views/outreach_screen.dart';

class ProfessorDetailScreen extends StatefulWidget {
  const ProfessorDetailScreen({super.key,required this.professorId,required this.university,
    required this.interests,required this.repository,required this.matching,this.profileRepository});
  final String professorId;
  final University university;
  final List<String> interests;
  final ProfessorRepository repository;
  final ProfileRepository? profileRepository;
  final ResearchMatchService matching;
  @override State<ProfessorDetailScreen> createState()=>_ProfessorDetailScreenState();
}
class _ProfessorDetailScreenState extends State<ProfessorDetailScreen> {
  Professor? person;String? error;bool loading=true;
  @override void initState(){super.initState();_load();}
  Future<void> _load()async {
    setState((){loading=true;error=null;});
    try{final p=await widget.repository.detail(widget.professorId);if(mounted)setState(()=>person=p);}
    catch(e){if(mounted)setState(()=>error=e.toString());}
    finally{if(mounted)setState(()=>loading=false);}
  }
  @override Widget build(BuildContext context){
    final p=person;
    if(loading)return Scaffold(appBar:AppBar(title:const Text('Researcher profile')),body:const Center(child:CircularProgressIndicator()));
    if(error!=null)return Scaffold(appBar:AppBar(),body:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(error!),TextButton(onPressed:_load,child:const Text('Retry'))])));
    if(p==null)return const Scaffold(body:Center(child:Text('No researcher found')));
    final match=widget.matching.calculate(p,widget.interests);
    return Scaffold(appBar:AppBar(title:const Text('Researcher profile')),body:ListView(children:[
      GradientHeader(title:p.name,subtitle:widget.university.name,icon:Icons.person_search_outlined),
      Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Wrap(spacing:8,children:[Chip(label:Text('${p.worksCount} works')),Chip(label:Text('${p.citations} citations'))]),
        const SizedBox(height:16),Text('Current research topics',style:Theme.of(context).textTheme.titleLarge),
        const SizedBox(height:8),if(p.topics.isEmpty)const Text('No topics available in OpenAlex')
          else Wrap(spacing:7,runSpacing:7,children:[for(final t in p.topics)Chip(label:Text(t))]),
        const SizedBox(height:22),Text('Your research alignment',style:Theme.of(context).textTheme.titleLarge),
        const SizedBox(height:8),
        if(widget.interests.isEmpty)const Text('Add research interests in the previous screen to see topic matching.')
        else Card(color:AppColors.mint,child:Padding(padding:const EdgeInsets.all(15),child:Column(
          crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('${match.score}% keyword overlap',style:const TextStyle(color:AppColors.primary,fontSize:19,fontWeight:FontWeight.bold)),
            const SizedBox(height:6),Text(match.hasData?'Shared topics: ${match.matchedTopics.join(', ')}':'No direct topic keywords matched.'),
          ]))),
        const SizedBox(height:22),Text('Research affiliations',style:Theme.of(context).textTheme.titleLarge),
        const SizedBox(height:8),Text(p.institutions.isEmpty?'No listed affiliations':p.institutions.join(' • ')),
        if(p.orcid!=null)...[const SizedBox(height:12),SelectableText('ORCID: ${p.orcid}')],
        const SizedBox(height:24),const Card(child:Padding(padding:EdgeInsets.all(16),child:Text(
          'Professor title, employment status, email address, and graduate supervision availability are not verified by OpenAlex. Confirm these details through official university sources before outreach.'))),
        const SizedBox(height:10), FilledButton.icon(
          onPressed: widget.profileRepository == null ? null : () async {
            final token = await widget.profileRepository!.api.tokenStore.read();
            if (!context.mounted) return;
            if (token == null || token.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sign in from the dashboard to send outreach.')));
              return;
            }
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => OutreachScreen(
              vm: OutreachViewModel(OutreachRepository(widget.profileRepository!.api)))));
          },
          icon: const Icon(Icons.mail_outline),
          label: const Text('Open professor outreach')),
        const SizedBox(height: 7),
        const Text('Find and verify the professor email from an official source before sending.'),
      ]))
    ]));
  }
}
