import 'package:flutter/foundation.dart';

import '../models/auth_user.dart';
import '../models/otp_challenge.dart';
import '../repositories/auth_repository.dart';

/// View state for registration, OTP verification,
/// authentication, session restoration and logout.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this.repository);

  final AuthRepository repository;

  AuthUser? user;
  OtpChallenge? challenge;

  String? error;

  bool loading = false;
  bool restoring = true;

  bool _isLoggingOut = false;

  bool get authenticated => user != null;

  bool get awaitingOtp => challenge != null;

  Future<void> restore() async {
    restoring = true;
    notifyListeners();

    try {
      user = await repository.restoreSession();
      error = null;
    } catch (exception) {
      user = null;
      error = null;

      if (kDebugMode) {
        debugPrint(
          '[SCHOLARMATCH AUTH] '
          'Session restore failed: '
          '${exception.runtimeType}',
        );
      }
    } finally {
      restoring = false;
      notifyListeners();
    }
  }

  Future<bool> login(
    String email,
    String password, {
    String? name,
  }) async {
    return _run(() async {
      challenge = name == null
          ? await repository.login(
              email,
              password,
            )
          : await repository.register(
              name,
              email,
              password,
            );
    });
  }

  Future<bool> verifyOtp(String otp) async {
    final pending = challenge;

    if (pending == null) {
      error = 'Please request a code first.';
      notifyListeners();
      return false;
    }

    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      error = 'Enter exactly six digits.';
      notifyListeners();
      return false;
    }

    return _run(() async {
      user = await repository.verify(
        pending.id,
        otp,
      );

      challenge = null;
    });
  }

  Future<bool> resendOtp() async {
    final pending = challenge;

    if (pending == null) {
      return false;
    }

    return _run(() async {
      challenge = await repository.resend(
        pending.id,
      );
    });
  }

  void cancelOtp() {
    challenge = null;
    error = null;
    notifyListeners();
  }

  /// Safely logs out even if the access token has
  /// expired or was already removed.
  Future<void> logout() async {
    if (_isLoggingOut) {
      return;
    }

    _isLoggingOut = true;
    loading = true;
    error = null;

    notifyListeners();

    try {
      await repository.logout();

      if (kDebugMode) {
        debugPrint(
          '[SCHOLARMATCH AUTH] '
          'Logout completed.',
        );
      }
    } catch (exception) {
      // Prevent unhandled exceptions from breaking
      // the logout flow.
      if (kDebugMode) {
        debugPrint(
          '[SCHOLARMATCH AUTH] '
          'Logout error: ${exception.runtimeType}',
        );
      }

      error = 'Could not complete logout. Please try again.';
    } finally {
      // Clear the in-memory authentication state.
      user = null;
      challenge = null;

      loading = false;
      _isLoggingOut = false;

      notifyListeners();
    }
  }

  Future<bool> _run(
    Future<void> Function() operation,
  ) async {
    loading = true;
    error = null;

    notifyListeners();

    try {
      await operation();
      return true;
    } catch (exception) {
      error = exception.toString();
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
