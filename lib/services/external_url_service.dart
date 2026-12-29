import 'package:flutter/services.dart';

abstract class ExternalUrlBackend {
  Future<bool> openUrl(String url);
}

class _MethodChannelExternalUrlBackend implements ExternalUrlBackend {
  const _MethodChannelExternalUrlBackend();

  static const MethodChannel _channel = MethodChannel('com.perdidev.hihuu/url');

  @override
  Future<bool> openUrl(String url) async {
    final result = await _channel.invokeMethod<bool>(
      'openUrl',
      <String, Object?>{'url': url},
    );
    return result ?? false;
  }
}

/// Safely opens external URLs (http, https, mailto, tel) via the native
/// platform viewer without adding heavy third-party dependencies.
class ExternalUrlService {
  ExternalUrlService._();

  static const Set<String> allowedSchemes = {'http', 'https', 'mailto', 'tel'};

  static ExternalUrlBackend _backend = const _MethodChannelExternalUrlBackend();

  static set backendForTesting(ExternalUrlBackend backend) {
    _backend = backend;
  }

  static void resetBackend() {
    _backend = const _MethodChannelExternalUrlBackend();
  }

  static bool isAllowedUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme) return false;
    final scheme = uri.scheme.toLowerCase();
    if (!allowedSchemes.contains(scheme)) return false;
    if ((scheme == 'http' || scheme == 'https') && uri.host.isEmpty) {
      return false;
    }
    return true;
  }

  static Future<bool> openUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (!isAllowedUrl(trimmed)) return false;
    try {
      return await _backend.openUrl(trimmed);
    } catch (_) {
      return false;
    }
  }
}
