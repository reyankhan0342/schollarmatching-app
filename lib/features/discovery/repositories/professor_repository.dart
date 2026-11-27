import 'package:dio/dio.dart';
import '../models/professor.dart';

class ProfessorPage {
  const ProfessorPage(this.items,this.page,this.total);
  final List<Professor> items;
  final int page,total;
}

/// Authors with most recent known affiliation at the selected university.
/// These are researchers/authors, not a verified directory of employed professors.
class ProfessorRepository {
  ProfessorRepository():_dio=Dio(BaseOptions(baseUrl:'https://api.openalex.org',
    connectTimeout:const Duration(seconds:15),receiveTimeout:const Duration(seconds:25)));
  final Dio _dio;
  Future<ProfessorPage> forUniversity(String universityId,{int page=1,String search=''}) async {
    final id=universityId.split('/').last;
    if(!RegExp(r'^I\d+$').hasMatch(id))throw ArgumentError('Invalid university ID');
    final response=await _dio.get('/authors',queryParameters:{
      'filter':'last_known_institutions.id:$id',
      'page':page,'per-page':25,'sort':'works_count:desc',
      if(search.trim().isNotEmpty)'search':search.trim(),
    });
    final raw=response.data as Map;
    final rows=raw['results'] is List?raw['results'] as List:const [];
    final meta=raw['meta'] is Map?raw['meta'] as Map:const {};
    return ProfessorPage(rows.whereType<Map>().map((x)=>Professor.fromJson(Map<String,dynamic>.from(x)))
      .where((x)=>x.id.isNotEmpty).toList(),page,(meta['count'] as num?)?.toInt()??0);
  }
  Future<Professor> detail(String professorId) async {
    final id=professorId.split('/').last;
    if(!RegExp(r'^A\d+$').hasMatch(id))throw ArgumentError('Invalid author ID');
    final response=await _dio.get('/authors/$id');
    return Professor.fromJson(Map<String,dynamic>.from(response.data as Map));
  }
  void dispose()=>_dio.close();
}
