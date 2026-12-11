import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../storage/token_store.dart';
import 'api_config.dart';
import 'api_exception.dart';

/// Central Laravel API client.
class ApiClient {
  ApiClient(this.tokenStore)
      : dio = Dio(
          BaseOptions(
            baseUrl: ApiConfig.baseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 40),
            sendTimeout: const Duration(seconds: 60),
            headers: const {
              'Accept': 'application/json',
            },
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (kDebugMode) {
            debugPrint(
              '[SCHOLARMATCH API] --> '
              '${request.method} ${request.uri.path}',
            );

            // Temporary diagnostics for research proposal saves only.
            // Never log access tokens, full request bodies, or private documents.
            final method = request.method.toUpperCase();
            final path = request.uri.path;
            if (path.contains('/research-proposals') &&
                (method == 'POST' || method == 'PUT')) {
              final payload = request.data;
              if (payload is Map) {
                debugPrint(
                  '[PROPOSAL DEBUG] '
                  'title=${payload['title']} '
                  'research_field=${payload['research_field']}',
                );
              } else {
                debugPrint(
                  '[PROPOSAL DEBUG] request body type=${payload.runtimeType}',
                );
              }
            }
          }
          handler.next(request);
        },
        onResponse: (response, handler) {
          if (kDebugMode) {
            _logResponse(response);
          }
          handler.next(response);
        },
        onError: (error, handler) {
          if (kDebugMode) {
            debugPrint(
              '[SCHOLARMATCH API] ERROR '
              '${error.requestOptions.method} '
              '${error.requestOptions.uri.path} '
              'HTTP ${error.response?.statusCode ?? 'NETWORK'} '
              '(${error.type})',
            );

            if (error.response != null) {
              _logResponse(error.response!);
            }
          }

          handler.next(error);
        },
      ),
    );
  }

  final TokenStore tokenStore;
  final Dio dio;

  void _logResponse(Response<dynamic> response) {
    final body = response.data;

    final type = response.headers.value(Headers.contentTypeHeader) ?? 'unknown';

    debugPrint(
      '[SCHOLARMATCH API] <-- '
      '${response.requestOptions.method} '
      '${response.requestOptions.uri.path} '
      'HTTP ${response.statusCode} '
      'content-type=$type '
      'bodyType=${body.runtimeType} '
      'redirects=${response.redirects.length}',
    );

    if (body is Map) {
      debugPrint(
        '[SCHOLARMATCH API] '
        'JSON keys=${body.keys.join(', ')} '
        'success=${body['success']} '
        'hasData=${body.containsKey('data')} '
        'hasErrors=${body.containsKey('errors')}',
      );
    } else if (body is String) {
      final trimmed = body.trimLeft();

      final match = RegExp(
        r'<title[^>]*>([^<]*)</title>',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(body);

      final title = match?.group(1)?.trim();

      debugPrint(
        '[SCHOLARMATCH API] '
        'textBody length=${body.length} '
        'looksHtml=${trimmed.startsWith('<')} '
        'looksJson=${trimmed.startsWith('{') || trimmed.startsWith('[')} '
        'htmlTitle=${title == null || title.isEmpty ? '(none)' : title}',
      );

      final isCvUpload =
          response.requestOptions.method.toUpperCase() == 'POST' &&
              response.requestOptions.uri.path.endsWith('/api/v1/cv');

      if (isCvUpload && trimmed.startsWith('<')) {
        final safeBody = body
            .replaceAll(
              RegExp(
                r'Bearer\s+[^\s<]+',
                caseSensitive: false,
              ),
              'Bearer [REDACTED]',
            )
            .replaceAll(
              RegExp(
                r'(password|token|secret)\s*[:=]\s*[^\s<]+',
                caseSensitive: false,
              ),
              '[REDACTED]',
            )
            .replaceAll('\r', ' ')
            .replaceAll('\n', ' ');

        final preview =
            safeBody.length > 800 ? safeBody.substring(0, 800) : safeBody;

        debugPrint('[SCHOLARMATCH CV HTML] $preview');
      }
    }
  }

  Future<Options> _options({
    bool auth = true,
    ResponseType? type,
  }) async {
    if (!ApiConfig.configured) {
      throw const ApiException(
        'API address missing. Set SCHOLARMATCH_API_BASE_URL.',
      );
    }

    final token = auth ? await tokenStore.read() : null;

    if (auth && (token == null || token.trim().isEmpty)) {
      throw const ApiException(
        'Please sign in again.',
        statusCode: 401,
      );
    }

    return Options(
      responseType: type,
      headers: auth ? {'Authorization': 'Bearer $token'} : const {},
    );
  }

  dynamic unpack(dynamic response) {
    dynamic body = response;

    if (body is String) {
      try {
        body = jsonDecode(body);
      } catch (_) {
        throw const ApiException(
          'Laravel returned HTML or other non-JSON content. '
          'Check the Laravel server output for this request.',
        );
      }
    }

    if (body is! Map) {
      throw ApiException(
        'Unexpected API response type: ${body.runtimeType}.',
      );
    }

    if (body['success'] != true) {
      throw ApiException(
        body['message']?.toString() ??
            'Laravel returned a response without success=true.',
      );
    }

    return body['data'];
  }

  dynamic _readResponse(Response<dynamic> response) {
    final status = response.statusCode ?? 0;

    if (status >= 300 && status < 400) {
      final locationHeader = response.headers.value('location');

      final redirectPath = Uri.tryParse(locationHeader ?? '')?.path;

      throw ApiException(
        'Laravel redirected this API request (HTTP $status). '
        'Redirect path: '
        '${redirectPath?.isNotEmpty == true ? redirectPath : '(unknown)'}. '
        'Check authentication and Laravel middleware.',
        statusCode: status,
      );
    }

    if (response.data is String) {
      final textBody = (response.data as String).trimLeft();

      if (textBody.startsWith('<')) {
        throw ApiException(
          'API returned HTML instead of JSON '
          '(HTTP $status) on '
          '${response.requestOptions.method} '
          '${response.requestOptions.uri.path}. '
          'Check the Laravel server output '
          'and route configuration.',
          statusCode: status,
        );
      }
    }

    return unpack(response.data);
  }

  /// Identifies the Laravel logout action.
  bool _isLogoutAction(String method, String path) {
    final httpMethod = method.toUpperCase();
    final route = Uri.tryParse(path)?.path ?? path;

    return (httpMethod == 'POST' || httpMethod == 'DELETE') &&
        (route.endsWith('/auth/logout') || route == '/logout');
  }

  /// Logout should work even when the access token is
  /// missing, expired, or the Laravel server is unavailable.
  ///
  /// Local credentials are cleared even if server-side
  /// token revocation fails.
  Future<void> _performLogout(
    String method,
    String path, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final token = await tokenStore.read();

      if (token == null || token.trim().isEmpty) {
        if (kDebugMode) {
          debugPrint(
            '[SCHOLARMATCH AUTH] '
            'No saved token. Clearing local session.',
          );
        }
        return;
      }

      if (!ApiConfig.configured) {
        if (kDebugMode) {
          debugPrint(
            '[SCHOLARMATCH AUTH] '
            'API not configured. Clearing local session.',
          );
        }
        return;
      }

      final response = await dio.request(
        path,
        data: data,
        options: Options(
          method: method,
          headers: {
            'Authorization': 'Bearer $token',
          },
          followRedirects: false,
          validateStatus: (status) =>
              status != null && status >= 200 && status < 400,
        ),
      );

      if (response.statusCode == 204 || response.data == null) {
        return;
      }

      _readResponse(response);
    } catch (error) {
      // Logout must not crash the app when a token
      // is expired, revoked or the network is offline.
      if (kDebugMode) {
        debugPrint(
          '[SCHOLARMATCH AUTH] '
          'Server logout failed (${error.runtimeType}). '
          'Clearing local session.',
        );
      }
    } finally {
      await tokenStore.clear();
    }
  }

  Future<bool> health() async {
    try {
      final result = await get(
        '/health',
        auth: false,
      );

      return result == null || result is Map;
    } catch (error) {
      throw ApiException.from(error);
    }
  }

  Future<dynamic> get(
    String path, {
    bool auth = true,
  }) async {
    try {
      final response = await dio.get(
        path,
        options: await _options(auth: auth),
      );

      return _readResponse(response);
    } catch (error) {
      throw ApiException.from(error);
    }
  }

  Future<dynamic> send(
    String method,
    String path, {
    Map<String, dynamic>? data,
    bool auth = true,
    Duration? receiveTimeout,
  }) async {
    try {
      final response = await dio.request(
        path,
        data: data,
        options: (await _options(auth: auth)).copyWith(
          method: method,
          receiveTimeout: receiveTimeout,
        ),
      );

      return _readResponse(response);
    } catch (error) {
      throw ApiException.from(error);
    }
  }

  Future<void> action(
    String method,
    String path, {
    Map<String, dynamic>? data,
    bool auth = true,
  }) async {
    // Logout is intentionally handled separately.
    if (_isLogoutAction(method, path)) {
      await _performLogout(
        method,
        path,
        data: data,
      );
      return;
    }

    try {
      final response = await dio.request(
        path,
        data: data,
        options: (await _options(auth: auth)).copyWith(
          method: method,
        ),
      );

      if (response.data == null || response.statusCode == 204) {
        return;
      }

      _readResponse(response);
    } catch (error) {
      throw ApiException.from(error);
    }
  }

  Future<dynamic> upload(
    String path,
    String field,
    String filePath,
  ) async {
    try {
      final file = await MultipartFile.fromFile(filePath);

      return await _postMultipart(
        path,
        field,
        file,
      );
    } catch (error) {
      throw ApiException.from(error);
    }
  }

  Future<dynamic> uploadBytes(
    String path,
    String field,
    Uint8List bytes, {
    required String fileName,
  }) async {
    if (bytes.isEmpty) {
      throw const ApiException(
        'The selected PDF is empty.',
      );
    }

    if (kDebugMode) {
      debugPrint(
        '[SCHOLARMATCH CV] '
        'PDF bytes=${bytes.length} '
        'field=$field',
      );
    }

    try {
      final file = MultipartFile.fromBytes(
        bytes,
        filename: fileName,
      );

      return await _postMultipart(
        path,
        field,
        file,
      );
    } catch (error) {
      throw ApiException.from(error);
    }
  }

  Future<dynamic> _postMultipart(
    String path,
    String field,
    MultipartFile file,
  ) async {
    try {
      final formData = FormData.fromMap({
        field: file,
      });

      final options = (await _options()).copyWith(
        followRedirects: false,
        validateStatus: (status) =>
            status != null && status >= 200 && status < 400,
      );

      final response = await dio.post(
        path,
        data: formData,
        options: options,
      );

      return _readResponse(response);
    } catch (error) {
      throw ApiException.from(error);
    }
  }

  Future<List<int>> download(String path) async {
    try {
      final response = await dio.get<List<int>>(
        path,
        options: await _options(
          type: ResponseType.bytes,
        ),
      );

      return response.data ?? [];
    } catch (error) {
      throw ApiException.from(error);
    }
  }

  void dispose() {
    dio.close();
  }
}
