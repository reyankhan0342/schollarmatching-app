/// Pass the origin at runtime using --dart-define; never ship a temporary tunnel.
/// Android emulator default is 10.0.2.2. Physical phones need your PC LAN IP.
abstract final class ApiConfig {
  static const origin = String.fromEnvironment('SCHOLARMATCH_API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8000');
  static String get baseUrl => '${origin.replaceAll(RegExp(r"/+$"), "")}/api/v1';
  static bool get configured {
    final uri = Uri.tryParse(origin);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.host.isNotEmpty;
  }
}
