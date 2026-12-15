import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/core/config/auth_redirect.dart';

void main() {
  group('isAuthRedirectUri', () {
    test('accepts only the PKCE confirmation link', () {
      expect(
        isAuthRedirectUri(
          Uri.parse('com.gamiya.app://auth/confirm?code=abc123'),
        ),
        isTrue,
      );
    });

    test('rejects implicit-flow fragment tokens (login CSRF guard)', () {
      expect(
        isAuthRedirectUri(
          Uri.parse(
            'com.gamiya.app://auth/confirm#access_token=x&refresh_token=y',
          ),
        ),
        isFalse,
      );
    });

    test('rejects wrong scheme, host, path, and missing code', () {
      expect(
        isAuthRedirectUri(Uri.parse('https://auth/confirm?code=x')),
        isFalse,
      );
      expect(
        isAuthRedirectUri(Uri.parse('com.gamiya.app://evil/confirm?code=x')),
        isFalse,
      );
      expect(
        isAuthRedirectUri(Uri.parse('com.gamiya.app://auth/other?code=x')),
        isFalse,
      );
      expect(
        isAuthRedirectUri(Uri.parse('com.gamiya.app://auth/confirm')),
        isFalse,
      );
    });
  });

  group('parseInviteCode', () {
    test('extracts and normalizes a valid invite code', () {
      expect(
        parseInviteCode(
          Uri.parse('com.gamiya.app://auth/invite?code=abcd1234'),
        ),
        'ABCD1234',
      );
    });

    test('rejects wrong scheme, host, path, and malformed codes', () {
      expect(
        parseInviteCode(Uri.parse('https://auth/invite?code=ABCD1234')),
        isNull,
      );
      expect(
        parseInviteCode(
          Uri.parse('com.gamiya.app://evil/invite?code=ABCD1234'),
        ),
        isNull,
      );
      expect(
        parseInviteCode(Uri.parse('com.gamiya.app://auth/other?code=ABCD1234')),
        isNull,
      );
      expect(
        parseInviteCode(Uri.parse('com.gamiya.app://auth/invite?code=SHORT')),
        isNull,
      );
      expect(
        parseInviteCode(Uri.parse('com.gamiya.app://auth/invite')),
        isNull,
      );
    });
  });
}
