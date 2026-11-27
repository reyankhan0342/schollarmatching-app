/// OpenAlex author record, not proof of an academic professor title or valid email.
class Professor {
  const Professor({required this.id,required this.name,this.orcid,this.worksCount=0,this.citations=0,
    this.topics=const [],this.institutions=const []});
  final String id,name;
  final String? orcid;
  final int worksCount,citations;
  final List<String> topics,institutions;
  String get shortId=>id.split('/').last;
  factory Professor.fromJson(Map<String,dynamic> json){
    final rawTopics=json['topics'] is List?json['topics'] as List:const [];
    final rawInstitutions=json['last_known_institutions'] is List?json['last_known_institutions'] as List:const [];
    return Professor(id:json['id']?.toString()??'',name:json['display_name']?.toString()??'Unknown researcher',
      orcid:json['orcid']?.toString(),worksCount:(json['works_count'] as num?)?.toInt()??0,
      citations:(json['cited_by_count'] as num?)?.toInt()??0,
      topics:rawTopics.whereType<Map>().map((x)=>x['display_name']?.toString()??'').where((x)=>x.isNotEmpty).take(12).toList(),
      institutions:rawInstitutions.whereType<Map>().map((x)=>x['display_name']?.toString()??'').where((x)=>x.isNotEmpty).toList());
  }
}
