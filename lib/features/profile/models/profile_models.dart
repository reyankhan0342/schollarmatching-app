/// Profile data as returned by Laravel, keeping snake_case serialization.
class StudentProfileRecord {
  const StudentProfileRecord(this.data);
  final Map<String,dynamic> data;
  factory StudentProfileRecord.fromApi(dynamic json) => StudentProfileRecord(json is Map ? Map<String,dynamic>.from(json):{});
  String get degree => data['desired_degree']?.toString() ?? '';
  List<String> get interests => data['research_interests'] is List
     ? (data['research_interests'] as List).map((e)=>e.toString()).toList() : [];
}

/// A single owned Laravel profile child record.
class ProfileItem {
  const ProfileItem(this.data);
  final Map<String,dynamic> data;
  String get id=>data['id'].toString();
}
