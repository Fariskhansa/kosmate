import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/utils/api_config.dart';

void main() {
  group('ApiConfig.resolveBaseUrl', () {
    test('uses API_BASE_URL override on web and mobile', () {
      const override = 'http://192.168.1.25:8080/api';
      expect(
        ApiConfig.resolveBaseUrl(definedBaseUrl: override, isWeb: true),
        override,
      );
      expect(
        ApiConfig.resolveBaseUrl(definedBaseUrl: override, isWeb: false),
        override,
      );
    });

    test('trims whitespace and trailing slashes from API_BASE_URL', () {
      expect(
        ApiConfig.resolveBaseUrl(
          definedBaseUrl: '  http://192.168.1.25:8080/api///  ',
          isWeb: false,
        ),
        'http://192.168.1.25:8080/api',
      );
    });

    test('falls back to platform defaults when API_BASE_URL is empty', () {
      expect(
        ApiConfig.resolveBaseUrl(definedBaseUrl: '', isWeb: true),
        'http://localhost:8080/api',
      );
      expect(
        ApiConfig.resolveBaseUrl(definedBaseUrl: '   ', isWeb: true),
        'http://localhost:8080/api',
      );
      expect(
        ApiConfig.resolveBaseUrl(definedBaseUrl: '', isWeb: false),
        'http://10.0.2.2:8080/api',
      );
      expect(
        ApiConfig.resolveBaseUrl(definedBaseUrl: '   ', isWeb: false),
        'http://10.0.2.2:8080/api',
      );
    });
  });
}
