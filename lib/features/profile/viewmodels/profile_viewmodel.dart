import 'package:flutter/foundation.dart';
import '../../../core/storage/profile_cache.dart';
import '../models/profile_models.dart';
import '../models/profile_schemas.dart';
import '../repositories/profile_repository.dart';

/// Isolated presentation state and commands for editable profile features.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this.repository,{this.userId,this.cache});
  final ProfileRepository repository;
  final String? userId;
  final ProfileCache? cache;
  bool offline=false;
  StudentProfileRecord? profile;
  List<ProfileItem> items=[];
  bool busy=false;
  String? error;
  Future<void> load() async {
    busy=true;error=null;notifyListeners();
    try {
      profile=await repository.load();offline=false;
      if(cache!=null&&userId!=null)await cache!.write(userId!,profile!.data);
    } catch(e) {
      final stored=(cache!=null&&userId!=null)?await cache!.read(userId!):null;
      if(stored!=null){profile=StudentProfileRecord(stored);offline=true;error='Offline: displaying cached profile. Changes require the server.';}
      else{error=e.toString();}
    } finally{busy=false;notifyListeners();}
  }
  Future<bool> save(Map<String,dynamic> fields) => _run(() async {
    profile=await repository.save(fields);offline=false;
    if(cache!=null&&userId!=null)await cache!.write(userId!,profile!.data);
  });
  Future<void> list(ProfileSchema schema) async => _run(() async {items=await repository.list(schema);});
  Future<bool> create(ProfileSchema schema,Map<String,dynamic> value)=>_run(() async {
    await repository.create(schema,value);items=await repository.list(schema);
  });
  Future<bool> update(ProfileSchema schema,String id,Map<String,dynamic> value)=>_run(() async {
    await repository.update(schema,id,value);items=await repository.list(schema);
  });
  Future<bool> delete(ProfileSchema schema,String id)=>_run(() async {
    await repository.delete(schema,id);items=await repository.list(schema);
  });
  Future<bool> _run(Future<void> Function() task) async {
    busy=true;error=null;notifyListeners();
    try {await task();return true;} catch(e) {error=e.toString();return false;}
    finally {busy=false;notifyListeners();}
  }
}
