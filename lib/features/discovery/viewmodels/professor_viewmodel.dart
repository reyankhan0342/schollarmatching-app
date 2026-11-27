import 'package:flutter/foundation.dart';
import 'package:scholar_match_app/features/dashboard/services/research_match_service.dart';
import '../models/professor.dart';
import '../repositories/professor_repository.dart';

class ProfessorViewModel extends ChangeNotifier {
  ProfessorViewModel(this.repository,{ResearchMatchService? matching}):matching=matching??const ResearchMatchService();
  final ProfessorRepository repository;
  final ResearchMatchService matching;
  List<Professor> items=[];
  List<String> interests=[];
  bool loading=false,loadingMore=false,profileLoading=false;
  Professor? selected;
  String? error;
  int page=0,total=0,_request=0;
  String universityId='',query='';
  bool get hasMore=>items.length<total&&!loading&&!loadingMore;
  void setInterests(List<String> values){interests=values;notifyListeners();}
  ResearchMatch match(Professor person)=>matching.calculate(person,interests);
  List<Professor> get matchedFirst {
    final data=[...items];data.sort((a,b)=>match(b).score.compareTo(match(a).score));return data;
  }
  Future<void> load(String id,{String search=''}) async {
    final request=++_request;universityId=id;query=search;items=[];page=0;total=0;error=null;loading=true;notifyListeners();
    try{final result=await repository.forUniversity(id,search:search);
      if(request!=_request)return;items=result.items;page=result.page;total=result.total;
    }catch(e){if(request==_request)error=e.toString();}
    finally{if(request==_request){loading=false;notifyListeners();}}
  }
  Future<void> loadMore() async {
    if(!hasMore)return;final request=_request;loadingMore=true;notifyListeners();
    try{final result=await repository.forUniversity(universityId,page:page+1,search:query);
      if(request!=_request)return;final seen=items.map((p)=>p.id).toSet();
      items=[...items,...result.items.where((p)=>seen.add(p.id))];page=result.page;total=result.total;
    }catch(e){if(request==_request)error=e.toString();}
    finally{if(request==_request){loadingMore=false;notifyListeners();}}
  }
  Future<void> loadDetail(String id) async {
    profileLoading=true;selected=null;error=null;notifyListeners();
    try{selected=await repository.detail(id);}catch(e){error=e.toString();}
    finally{profileLoading=false;notifyListeners();}
  }
}
