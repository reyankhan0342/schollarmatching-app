import 'package:flutter_test/flutter_test.dart';
import 'package:scholar_match_app/core/network/api_client.dart';
import 'package:scholar_match_app/core/storage/token_store.dart';
import 'package:scholar_match_app/features/auth/repositories/auth_repository.dart';
import 'package:scholar_match_app/features/profile/models/profile_schemas.dart';
import 'package:scholar_match_app/features/profile/repositories/profile_repository.dart';

class MemoryTokens extends TokenStore {
  String? value;
  @override Future<String?> read() async => value;
  @override Future<void> save(String token) async { value = token; }
  @override Future<void> clear() async { value = null; }
}

class FakeApi extends ApiClient {
  FakeApi(TokenStore tokens) : super(tokens);
  String? method, path;
  Map<String, dynamic>? payload;
  dynamic answer;
  @override Future<dynamic> send(String method, String path,
      {Map<String, dynamic>? data, bool auth = true}) async {
    this.method = method; this.path = path; payload = data;
    return answer;
  }
  @override Future<dynamic> get(String path, {bool auth = true}) async {
    this.path = path; return answer;
  }
}

void main() {
  test('OTP login returns challenge, not an early access token', () async {
    final tokens = MemoryTokens();
    final api = FakeApi(tokens)..answer = {
      'verification_required': true,
      'challenge_id': '123e4567-e89b-12d3-a456-426614174000',
      'email_masked': 'a***@example.com', 'expires_in': 300,
    };
    final repo = AuthRepository(api, tokens);
    final challenge = await repo.login('a@example.com', 'securePass123');
    expect(challenge.maskedEmail, 'a***@example.com');
    expect(api.path, '/auth/login');
    expect(tokens.value, isNull);
  });

  test('Registration includes password confirmation', () async {
    final tokens = MemoryTokens();
    final api = FakeApi(tokens)..answer = {
      'challenge_id': '123e4567-e89b-12d3-a456-426614174000',
      'expires_in': 300,
    };
    await AuthRepository(api, tokens).register('Student', 's@example.com', 'securePass123');
    expect(api.path, '/auth/register');
    expect(api.payload!['password_confirmation'], 'securePass123');
  });

  test('Token is saved only after successful OTP verification', () async {
    final tokens = MemoryTokens();
    final api = FakeApi(tokens)..answer = {
      'user': {'id': 7, 'name': 'Student', 'email': 's@example.com'},
      'access_token': '7|test-sanctum-token',
    };
    final user = await AuthRepository(api, tokens)
      .verify('123e4567-e89b-12d3-a456-426614174000', '028078');
    expect(user.id, '7');
    expect(tokens.value, '7|test-sanctum-token');
    expect(api.path, '/auth/verify-otp');
    expect(api.payload!['otp'], '028078');
  });

  test('Profile repository uses actual Laravel /profile envelope', () async {
    final tokens = MemoryTokens();
    final api = FakeApi(tokens)..answer = {
      'user': {'id': 7}, 'profile': {'country': 'Pakistan'},
    };
    final record = await ProfileRepository(api).load();
    expect(api.path, '/profile');
    expect(record.data['country'], 'Pakistan');
  });

  test('Work experience collection uses /work-experiences', () async {
    final tokens = MemoryTokens();
    final api = FakeApi(tokens)..answer = {
      'experiences': [ {'id': 13, 'job_title': 'Developer'} ],
    };
    final items = await ProfileRepository(api).list(ProfileSchemas.experience);
    expect(api.path, '/work-experiences');
    expect(items.single.id, '13');
  });
}
