import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('mapException', () {
    test('keeps an existing AppError', () {
      const error = NetworkError();
      expect(mapException(error), same(error));
    });

    test('maps a timeout to a network error', () {
      expect(mapException(TimeoutException('timed out')), isA<NetworkError>());
    });

    test('maps a socket failure to a network error', () {
      expect(
        mapException(const SocketException('unreachable')),
        isA<NetworkError>(),
      );
    });

    test('maps insufficient privilege to an auth error', () {
      final error = mapException(
        const PostgrestException(message: 'denied', code: '42501'),
      );

      expect(error, isA<AuthError>());
      expect(error.code, '42501');
    });

    test('maps a missing row to a not-found error', () {
      expect(
        mapException(
          const PostgrestException(message: 'no rows', code: 'PGRST116'),
        ),
        isA<NotFoundError>(),
      );
    });

    test('maps an RPC raise to validation with the business code', () {
      final error = mapException(
        const PostgrestException(message: 'GAMIYA_FULL', code: 'P0001'),
      );

      expect(error, isA<ValidationError>());
      expect(error.code, 'GAMIYA_FULL');
    });

    test('maps an unknown database failure to a server error', () {
      final error = mapException(
        const PostgrestException(message: 'boom', code: 'XX000'),
      );

      expect(error, isA<ServerError>());
      expect(error.code, 'XX000');
    });

    test('maps an unknown object to an unexpected error', () {
      expect(mapException(StateError('huh')), isA<UnexpectedError>());
    });
  });
}
