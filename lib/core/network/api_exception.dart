import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.errors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>> errors;

  @override
  String toString() => message;

  factory ApiException.from(Object error) {
    if (error is ApiException) {
      return error;
    }

    if (error is DioException) {
      final raw = error.response?.data;
      final body = raw is Map ? raw : const {};
      final code = error.response?.statusCode;

      final validation = <String, List<String>>{};

      if (body['errors'] is Map) {
        (body['errors'] as Map).forEach((key, value) {
          validation[key.toString()] = value is List
              ? value.map((item) => item.toString()).toList()
              : [value.toString()];
        });
      }

      final serverMessage = body['message']?.toString().trim() ?? '';

      String message;

      if (code == 401) {
        message = serverMessage.isNotEmpty
            ? serverMessage
            : 'Authentication failed. Please log in again.';
      } else if (code == 403) {
        message = serverMessage.isNotEmpty
            ? serverMessage
            : 'You do not have permission to perform this action.';
      } else if (code == 413) {
        message = 'File exceeds the server upload limit.';
      } else if (code == 404) {
        message = serverMessage.isNotEmpty
            ? serverMessage
            : 'API endpoint not found.';
      } else if (code == 422) {
        message = serverMessage.isNotEmpty
            ? serverMessage
            : 'Invalid information provided.';
      } else if (code == 429) {
        message = serverMessage.isNotEmpty
            ? serverMessage
            : 'Too many requests. Please try again later.';
      } else if (code == null) {
        message =
            'Cannot reach Laravel API. Check your server and network connection.';
      } else {
        message = serverMessage.isNotEmpty
            ? serverMessage
            : 'Request failed (HTTP $code).';
      }

      if (validation.isNotEmpty) {
        final details = validation.entries
            .map(
              (entry) => '${entry.key}: ${entry.value.join(', ')}',
            )
            .join('; ');

        if (!message.contains(details)) {
          message = '$message\n$details';
        }
      }

      return ApiException(
        message,
        statusCode: code,
        errors: validation,
      );
    }

    return ApiException(error.toString());
  }
}
