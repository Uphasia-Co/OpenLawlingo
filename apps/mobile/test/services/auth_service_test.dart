import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:open_lawlingo_mobile/services/auth_service.dart';

void main() {
  group('AuthService.thaiAuthMessage', () {
    test('maps the Supabase codes seen in the smoke test to Thai', () {
      expect(
        AuthService.thaiAuthMessage(
          const AuthException('x', code: 'email_address_invalid'),
        ),
        contains('อีเมล'),
      );
      expect(
        AuthService.thaiAuthMessage(
          const AuthException('x', code: 'invalid_credentials'),
        ),
        'อีเมลหรือรหัสผ่านไม่ถูกต้อง',
      );
      expect(
        AuthService.thaiAuthMessage(
          const AuthException('x', code: 'email_not_confirmed'),
        ),
        contains('ยืนยันอีเมล'),
      );
      expect(
        AuthService.thaiAuthMessage(
          const AuthException('x', code: 'over_email_send_rate_limit'),
        ),
        contains('ขีดจำกัด'),
      );
      expect(
        AuthService.thaiAuthMessage(
          const AuthException('x', code: 'user_already_exists'),
        ),
        contains('มีบัญชีอยู่แล้ว'),
      );
    });

    test('turns a network failure into a connection message', () {
      expect(
        AuthService.thaiAuthMessage(
          Exception('SocketException: Failed host lookup: x'),
        ),
        contains('อินเทอร์เน็ต'),
      );
    });

    test('keeps the original text for unknown errors', () {
      expect(AuthService.thaiAuthMessage(Exception('boom')), contains('boom'));
    });
  });
}
