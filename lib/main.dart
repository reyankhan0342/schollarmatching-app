import 'package:flutter/material.dart';
import 'app.dart';
import 'core/network/api_client.dart';
import 'core/storage/token_store.dart';
import 'features/auth/repositories/auth_repository.dart';
import 'features/auth/viewmodels/auth_viewmodel.dart';
import 'features/discovery/repositories/university_repository.dart';
import 'features/discovery/viewmodels/university_viewmodel.dart';
import 'features/profile/repositories/profile_repository.dart';

/// Flutter entry point. No Firebase startup or service credentials.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final tokens=TokenStore();
  final api=ApiClient(tokens);
  runApp(ScholarMatchApp(auth:AuthViewModel(AuthRepository(api,tokens)),
    profile:ProfileRepository(api),universities:UniversityViewModel(UniversityRepository())));
}
