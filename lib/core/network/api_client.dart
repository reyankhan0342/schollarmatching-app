import 'package:dio/dio.dart';
import '../storage/token_store.dart';
import 'api_config.dart';
import 'api_exception.dart';

/// Typed HTTP boundary for documented Laravel /api/v1 endpoints.
class ApiClient {
  ApiClient(this.tokenStore) : dio = Dio(BaseOptions(baseUrl: ApiConfig.baseUrl,
    connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 40),
    headers: {'Accept': 'application/json'}));
  final TokenStore tokenStore;
  final Dio dio;
  Future<Options> _options({bool auth = true, ResponseType? type}) async {
    if (!ApiConfig.configured) throw const ApiException('API origin missing. Set SCHOLARMATCH_API_BASE_URL.');
    final t = auth ? await tokenStore.read() : null;
    if (auth && (t == null || t.isEmpty)) throw const ApiException('Please sign in.', statusCode: 401);
    return Options(responseType: type, headers: auth ? {'Authorization': 'Bearer $t'} : {});
  }
  dynamic unpack(dynamic value) {
    if (value is! Map || value['success'] != true) {
      throw ApiException(value is Map ? value['message']?.toString() ?? 'Invalid API response.' : 'Invalid API response.');
    }
    return value['data'];
  }
  Future<bool> health() async {
    try { final result=await get('/health',auth:false); return result==null || result is Map; }
    catch(e){throw ApiException.from(e);}
  }
  Future<dynamic> get(String path, {bool auth = true}) async {
    try { return unpack((await dio.get(path, options: await _options(auth: auth))).data); }
    catch(e) { throw ApiException.from(e); }
  }
  Future<dynamic> send(String method,String path,{Map<String,dynamic>? data,bool auth = true}) async {
    try { final result = await dio.request(path, data:data, options:(await _options(auth:auth)).copyWith(method:method));
      return unpack(result.data); } catch(e) { throw ApiException.from(e); }
  }
  Future<void> action(String method,String path,{Map<String,dynamic>? data,bool auth=true}) async {
    try { final result = await dio.request(path,data:data,options:(await _options(auth:auth)).copyWith(method:method));
      if (result.data is Map && result.data['success'] != true) throw const ApiException('Request failed.');
    } catch(e) { throw ApiException.from(e); }
  }
  Future<dynamic> upload(String path,String field,String filePath) async {
    try { final data=FormData.fromMap({field:await MultipartFile.fromFile(filePath)});
      final result=await dio.post(path,data:data,options:await _options());return unpack(result.data);
    } catch(e) { throw ApiException.from(e); }
  }
  Future<List<int>> download(String path) async {
    try { final result=await dio.get<List<int>>(path,options:await _options(type:ResponseType.bytes));
      return result.data ?? []; } catch(e) { throw ApiException.from(e); }
  }
  void dispose()=>dio.close();
}
