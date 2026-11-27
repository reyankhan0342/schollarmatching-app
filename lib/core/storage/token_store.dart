import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores only the Laravel Sanctum bearer token; never Google tokens.
class TokenStore {
  TokenStore({FlutterSecureStorage? storage}) : _storage = storage ?? const FlutterSecureStorage();
  static const key = 'scholarmatch_access_token';
  final FlutterSecureStorage _storage;
  Future<String?> read() => _storage.read(key: key);
  Future<void> save(String token) => _storage.write(key: key, value: token);
  Future<void> clear() => _storage.delete(key: key);
}
