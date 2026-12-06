import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/core/config/app_config.dart';

void main() {
  group('AppConfig.parse', () {
    test('accepts a valid local configuration', () {
      final config = AppConfig.parse(
        supabaseUrl: 'http://127.0.0.1:54321',
        publishableKey: 'sb_publishable_test',
      );

      expect(config.supabaseUrl, 'http://127.0.0.1:54321');
      expect(config.publishableKey, 'sb_publishable_test');
    });

    test('trims surrounding whitespace', () {
      final config = AppConfig.parse(
        supabaseUrl: '  https://example.supabase.co  ',
        publishableKey: '  public-key  ',
      );

      expect(config.supabaseUrl, 'https://example.supabase.co');
      expect(config.publishableKey, 'public-key');
    });

    test('rejects a missing URL', () {
      expect(
        () => AppConfig.parse(supabaseUrl: '   ', publishableKey: 'key'),
        throwsA(
          isA<AppConfigException>().having(
            (error) => error.message,
            'message',
            contains('SUPABASE_URL is missing'),
          ),
        ),
      );
    });

    test('rejects a URL without an http(s) scheme', () {
      expect(
        () => AppConfig.parse(
          supabaseUrl: '127.0.0.1:54321',
          publishableKey: 'key',
        ),
        throwsA(
          isA<AppConfigException>().having(
            (error) => error.message,
            'message',
            contains('absolute http(s) URL'),
          ),
        ),
      );
    });

    test('rejects a missing publishable key', () {
      expect(
        () => AppConfig.parse(
          supabaseUrl: 'http://127.0.0.1:54321',
          publishableKey: '',
        ),
        throwsA(
          isA<AppConfigException>().having(
            (error) => error.message,
            'message',
            contains('SUPABASE_PUBLISHABLE_KEY is missing'),
          ),
        ),
      );
    });

    test('rejects a secret key', () {
      expect(
        () => AppConfig.parse(
          supabaseUrl: 'http://127.0.0.1:54321',
          publishableKey: 'sb_secret_do_not_ship',
        ),
        throwsA(
          isA<AppConfigException>().having(
            (error) => error.message,
            'message',
            contains('secret key'),
          ),
        ),
      );
    });

    test('never prints the publishable key', () {
      final config = AppConfig.parse(
        supabaseUrl: 'http://127.0.0.1:54321',
        publishableKey: 'sb_publishable_test',
      );

      expect(config.toString(), isNot(contains('sb_publishable_test')));
      expect(config.toString(), contains('<redacted>'));
    });
  });
}
