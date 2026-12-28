import 'package:flutter/services.dart';

class AppIconOption {
  const AppIconOption({
    required this.key,
    required this.label,
    required this.subtitle,
  });

  final String key;
  final String label;
  final String subtitle;

  String get assetPath => 'assets/app_icons/$key.png';
}

class AppIconService {
  static const MethodChannel _channel =
      MethodChannel('com.perdidev.hihuu/app_icon');

  static const String defaultKey = 'kedip_hitam';

  static const List<AppIconOption> options = [
    AppIconOption(
      key: 'kedip_hitam',
      label: 'Kedip',
      subtitle: 'Latar hitam',
    ),
    AppIconOption(
      key: 'melet_closeup_kuning',
      label: 'Melet Close-up',
      subtitle: 'Latar kuning',
    ),
    AppIconOption(
      key: 'melet_full_kuning',
      label: 'Melet Full',
      subtitle: 'Latar kuning',
    ),
    AppIconOption(
      key: 'senang_biru',
      label: 'Senang',
      subtitle: 'Latar biru',
    ),
    AppIconOption(
      key: 'keren_jempol',
      label: 'Keren',
      subtitle: 'Biru tua',
    ),
    AppIconOption(
      key: 'ceria_pesta',
      label: 'Pesta',
      subtitle: 'Balon & konfeti',
    ),
    AppIconOption(
      key: 'berpikir_krem',
      label: 'Berpikir',
      subtitle: 'Latar krem',
    ),
    AppIconOption(
      key: 'tidur_malam',
      label: 'Tidur',
      subtitle: 'Kamar malam',
    ),
    AppIconOption(
      key: 'kaget_meteor',
      label: 'Kaget',
      subtitle: 'Gunung berapi',
    ),
  ];

  static Future<String> getCurrentIcon() async {
    try {
      final result = await _channel.invokeMethod<String>('getCurrentIcon');
      return result ?? defaultKey;
    } on MissingPluginException {
      return defaultKey;
    } catch (_) {
      return defaultKey;
    }
  }

  static Future<bool> setIcon(String iconKey) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'setIcon',
        {'iconKey': iconKey},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
