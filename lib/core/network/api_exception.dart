import 'package:dio/dio.dart';

/// Domain error carrying Laravel's field-level 422 validation messages.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.errors = const {}});
  final String message;
  final int? statusCode;
  final Map<String, List<String>> errors;
  @override String toString() => message;
  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final raw = error.response?.data;
      final map = raw is Map ? raw : const {};
      final validation = <String,List<String>>{};
      if (map['errors'] is Map) {
        (map['errors'] as Map).forEach((key,value) { validation[key.toString()] = value is List
          ? value.map((e) => e.toString()).toList() : [value.toString()]; });
      }
      final code = error.response?.statusCode;
      final message = map['message']?.toString() ?? (code == 401 ? 'Session expired. Please sign in again.'
        : code == null ? 'Cannot reach server. Check connection and API URL.' : 'Request failed ($code).');
      return ApiException(message, statusCode: code, errors: validation);
    }
    return ApiException(error.toString());
  }
}
