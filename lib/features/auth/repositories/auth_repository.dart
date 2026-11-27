import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_store.dart';
import '../models/auth_user.dart';
import '../models/otp_challenge.dart';

/// Laravel Sanctum login: credentials -> email challenge -> verification -> token.
class AuthRepository {
  const AuthRepository(this.api, this.tokens);
  final ApiClient api;
  final TokenStore tokens;

  Future<OtpChallenge> login(String email, String password) async {
    final data = await api.send('POST', '/auth/login', auth: false,
      data: {'email': email.trim().toLowerCase(), 'password': password});
    return _challenge(data);
  }

  Future<OtpChallenge> register(String name, String email, String password) async {
    final data = await api.send('POST', '/auth/register', auth: false, data: {
      'name': name.trim(), 'email': email.trim().toLowerCase(),
      'password': password, 'password_confirmation': password,
    });
    return _challenge(data);
  }

  Future<OtpChallenge> resend(String id) async {
    final data = await api.send('POST', '/auth/resend-otp', auth: false,
      data: {'challenge_id': id});
    return _challenge(data);
  }

  OtpChallenge _challenge(dynamic data) {
    if (data is! Map) {
      throw const ApiException('Invalid OTP challenge returned by Laravel.');
    }
    try { return OtpChallenge.fromJson(data); }
    catch (_) { throw const ApiException('Missing OTP challenge ID.'); }
  }

  Future<AuthUser> verify(String id, String otp) async {
    final data = await api.send('POST', '/auth/verify-otp', auth: false,
      data: {'challenge_id': id, 'otp': otp.trim()});
    if (data is! Map || data['user'] is! Map || data['access_token'] is! String) {
      throw const ApiException('Verification succeeded but session data is missing.');
    }
    final token = data['access_token'] as String;
    if (token.isEmpty) throw const ApiException('Access token is empty.');
    final user = AuthUser.fromJson(data['user'] as Map);
    await tokens.save(token);
    return user;
  }

  Future<AuthUser?> restoreSession() async {
    if ((await tokens.read())?.isEmpty ?? true) return null;
    try { return await me(); }
    on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await tokens.clear();
        return null;
      }
      rethrow;
    }
  }

  Future<AuthUser> me() async {
    final data = await api.get('/auth/me');
    if (data is! Map || data['user'] is! Map) {
      throw const ApiException('Invalid authenticated user response.');
    }
    return AuthUser.fromJson(data['user'] as Map);
  }

  Future<void> logout() async {
    try { await api.action('POST', '/auth/logout'); }
    finally { await tokens.clear(); }
  }
}
