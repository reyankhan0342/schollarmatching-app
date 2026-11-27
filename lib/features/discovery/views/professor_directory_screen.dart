import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/gradient_header.dart';
import '../models/university.dart';
import '../repositories/professor_repository.dart';
import '../viewmodels/professor_viewmodel.dart';
import '../../profile/repositories/profile_repository.dart';
import 'professor_detail_screen.dart';

class ProfessorDirectoryScreen extends StatefulWidget {
  const ProfessorDirectoryScreen({super.key,required this.university,this.profileRepository});
  final University university;
  final ProfileRepository? profileRepository;
  @override State<ProfessorDirectoryScreen> createState()=>_ProfessorDirectoryScreenState();
}
class _ProfessorDirectoryScreenState extends State<ProfessorDirectoryScreen> {
  late final ProfessorViewModel vm=ProfessorViewModel(ProfessorRepository());
  final search=TextEditingController();
  final interests=TextEditingController();
  bool matchesFirst=true;
  @override void initState(){super.initState();vm.addListener(_refresh);vm.load(widget.university.id);_loadProfile();}
  Future<void> _loadProfile()async {
    if(widget.profileRepository==null)return;
    try{
      final profile=await widget.profileRepository!.loadResearch();
      if(!mounted)return;
      interests.text=profile.interests.join(', ');
      vm.setInterests(profile.interests);
    }catch(_){/* Guest users can enter interests manually. */}
  }
  void _refresh(){if(mounted)setState((){});}
  @override Widget build(BuildContext context){
    final researchers=matchesFirst?vm.matchedFirst:vm.items;
    return Scaffold(appBar:AppBar(title:const Text('University researchers')),
      body:Column(children:[GradientHeader(title:widget.university.name,
        subtitle:'Researchers linked by latest known OpenAlex affiliation',icon:Icons.groups_outlined),
        Padding(padding:const EdgeInsets.fromLTRB(18,14,18,0),child:TextField(controller:interests,
          decoration:const InputDecoration(labelText:'My research interests',hintText:'AI, machine learning, education',prefixIcon:Icon(Icons.psychology_outlined)),
          onChanged:(v)=>vm.setInterests(v.split(RegExp(r'[,;\n]')).map((e)=>e.trim()).where((e)=>e.isNotEmpty).toList()))),
        Padding(padding:const EdgeInsets.fromLTRB(18,10,18,0),child:Row(children:[
          Expanded(child:TextField(controller:search,onSubmitted:(text)=>vm.load(widget.university.id,search:text),
            decoration:const InputDecoration(hintText:'Find researcher',prefixIcon:Icon(Icons.search)))),
          const SizedBox(width:6),IconButton(onPressed:()=>vm.load(widget.university.id,search:search.text),icon:const Icon(Icons.search))
        ])),
        SwitchListTile.adaptive(title:const Text('Show research matches first'),value:matchesFirst,
          onChanged:(v)=>setState(()=>matchesFirst=v),dense:true),
        if(vm.loading)const LinearProgressIndicator(),
        Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(18,6,18,28),children:[
          if(vm.error!=null)Text(vm.error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
          if(!vm.loading&&researchers.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('No researchers found in this OpenAlex affiliation listing.')),
          for(final person in researchers)Builder(builder:(context){
            final match=vm.match(person);
            return Card(margin:const EdgeInsets.only(bottom:10),child:ListTile(
              leading:CircleAvatar(backgroundColor:AppColors.lavender,child:Text(person.name.isEmpty?'?':person.name[0],style:const TextStyle(color:AppColors.primary))),
              title:Text(person.name,style:const TextStyle(fontWeight:FontWeight.w700)),
              subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text('${person.worksCount} works • ${person.citations} citations'),
                if(match.hasData)Text('Keyword match: ${match.score}% • ${match.matchedTopics.take(2).join(', ')}',
                  style:const TextStyle(color:AppColors.green)),
              ]),isThreeLine:match.hasData,
              trailing:const Icon(Icons.chevron_right),
              onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>ProfessorDetailScreen(
                professorId:person.id,university:widget.university,interests:vm.interests,
                repository:vm.repository,matching:vm.matching,profileRepository:widget.profileRepository))),
            ));
          }),
          if(vm.loadingMore)const Center(child:CircularProgressIndicator()),
          if(vm.hasMore)Center(child:TextButton(onPressed:vm.loadMore,child:const Text('Load more researchers'))),
          const Padding(padding:EdgeInsets.only(top:8),child:Text('Matches are simple topic-keyword overlap, not AI recommendations. OpenAlex authors are not verified university employees or email contacts.')),
        ]))
      ]));
  }
  @override void dispose(){vm.removeListener(_refresh);search.dispose();interests.dispose();vm.repository.dispose();vm.dispose();super.dispose();}
}
