import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:used_craft_track/core/utils/input_sanitizer.dart';
import 'package:used_craft_track/models/app_user.dart';
import 'package:used_craft_track/models/security_audit_log.dart';
import 'package:used_craft_track/services/security_service.dart';

void main() {
  test('role permissions restrict admin actions accurately', () {
    expect(
      RolePermissions.hasPermission(UserRole.customer, AppPermission.browseCatalog),
      isTrue,
    );
    expect(
      RolePermissions.hasPermission(UserRole.customer, AppPermission.manageUsers),
      isFalse,
    );
    expect(
      RolePermissions.hasPermission(UserRole.agent, AppPermission.verifyDocuments),
      isTrue,
    );
    expect(
      RolePermissions.hasPermission(UserRole.agent, AppPermission.issueRefunds),
      isFalse,
    );
    expect(
      RolePermissions.hasPermission(UserRole.admin, AppPermission.viewAuditLogs),
      isTrue,
    );
  });

  test('encrypt-then-MAC roundtrips plaintext and rejects tampering', () {
    final env = SecurityEnvelope(
      masterKey: Uint8List.fromList(List.generate(32, (i) => i + 1)),
    );
    final cipher = env.encryptString('ABCDE1234F');
    expect(cipher, isNot(contains('ABCDE1234F')));
    expect(env.decryptString(cipher), 'ABCDE1234F');

    final tampered = '${cipher.substring(0, cipher.length - 2)}XX';
    expect(() => env.decryptString(tampered), throwsA(isA<StateError>()));
  });

  test('input protection sanitizes HTML and enforces rate limit', () {
    expect(
      InputProtection.sanitizeText('Hello <script>alert(1)</script>'),
      'Hello scriptalert(1)/script',
    );
    expect(InputProtection.containsSuspiciousPayload('<script>x'), isTrue);
    expect(InputProtection.isValidPlate('TN37CX4521'), isTrue);
    expect(InputProtection.isValidEmail('user@example.com'), isTrue);

    final limiter = SlidingWindowRateLimiter(maxRequests: 2);
    expect(limiter.allow('otp:+1555'), isTrue);
    expect(limiter.allow('otp:+1555'), isTrue);
    expect(limiter.allow('otp:+1555'), isFalse);
  });
}
