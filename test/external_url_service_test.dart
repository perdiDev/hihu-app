import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/services/external_url_service.dart';

class _FakeExternalUrlBackend implements ExternalUrlBackend {
  final List<String> opened = [];
  bool returnValue = true;

  @override
  Future<bool> openUrl(String url) async {
    opened.add(url);
    return returnValue;
  }
}

void main() {
  late _FakeExternalUrlBackend fakeBackend;

  setUp(() {
    fakeBackend = _FakeExternalUrlBackend();
    ExternalUrlService.backendForTesting = fakeBackend;
  });

  tearDown(() {
    ExternalUrlService.resetBackend();
  });

  group('ExternalUrlService', () {
    test('allows http, https, mailto, and tel URLs', () async {
      expect(await ExternalUrlService.openUrl('https://example.com'), isTrue);
      expect(await ExternalUrlService.openUrl('http://example.com/a'), isTrue);
      expect(await ExternalUrlService.openUrl('mailto:hi@example.com'), isTrue);
      expect(await ExternalUrlService.openUrl('tel:+628123456789'), isTrue);
      expect(fakeBackend.opened.length, 4);
    });

    test('rejects unsafe or malformed URLs without calling backend', () async {
      expect(await ExternalUrlService.openUrl('javascript:alert(1)'), isFalse);
      expect(await ExternalUrlService.openUrl('file:///etc/passwd'), isFalse);
      expect(await ExternalUrlService.openUrl('content://secret'), isFalse);
      expect(await ExternalUrlService.openUrl('https://'), isFalse);
      expect(await ExternalUrlService.openUrl('   '), isFalse);
      expect(fakeBackend.opened, isEmpty);
    });
  });
}
