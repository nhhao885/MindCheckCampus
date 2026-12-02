import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;

/// Nguồn cấu hình API duy nhất cho toàn bộ ứng dụng Flutter (Mobile ADB, Chrome Local & Contabo Production).
/// - Ưu tiên `--dart-define=API_BASE_URL=...` (hoặc tương thích ngược `MINDCHECK_API_URL`).
/// - Trên bản Web Release không truyền `API_BASE_URL`: tự động dùng cùng origin `${Uri.base.origin}/v1` (sau Nginx reverse proxy).
/// - Ở chế độ Debug / Mobile ADB Xiaomi 15T / Chrome Local: mặc định `http://127.0.0.1:8000/v1`.
class MindCheckApiConfig {
  MindCheckApiConfig._();

  static const String _envApiBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');
  static const String _legacyApiUrl =
      String.fromEnvironment('MINDCHECK_API_URL', defaultValue: '');

  static const String _localDebugOrigin =
      'http://127.0.0.1:8000'; // Nguồn duy nhất cho môi trường phát triển cục bộ

  static String normalizeToV1(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) return '$_localDebugOrigin/v1';
    if (trimmed.endsWith('/v1')) return trimmed;
    return '$trimmed/v1';
  }

  static String get localApiV1Url => '$_localDebugOrigin/v1';

  static String get defaultApiV1Url {
    if (_envApiBaseUrl.trim().isNotEmpty) {
      return normalizeToV1(_envApiBaseUrl);
    }
    if (_legacyApiUrl.trim().isNotEmpty) {
      return normalizeToV1(_legacyApiUrl);
    }
    if (kIsWeb && kReleaseMode) {
      final origin = Uri.base.origin;
      if (origin.startsWith('http://') || origin.startsWith('https://')) {
        return normalizeToV1(origin);
      }
    }
    return localApiV1Url;
  }
}
