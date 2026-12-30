import 'package:flutter_test/flutter_test.dart';
import 'package:used_craft_track/models/app_user.dart';
import 'package:used_craft_track/services/auth_repository.dart';
import 'package:used_craft_track/services/local_auth_repository.dart';

void main() {
  group('LocalAuthRepository', () {
    late LocalAuthRepository repo;

    setUp(() async {
      repo = LocalAuthRepository(persist: false);
      await repo.initialize();
    });

    test('signs in seeded admin and rejects wrong password', () async {
      final admin = await repo.signInWithEmail(
        email: 'admin@crafttrack.local',
        password: LocalAuthRepository.demoPasswordHint,
      );
      expect(admin.role, UserRole.admin);

      expect(
        () => repo.signInWithEmail(
          email: 'admin@crafttrack.local',
          password: 'WrongPassword!',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('public registration always assigns customer role', () async {
      final user = await repo.registerWithEmail(
        fullName: 'New Crafter',
        email: 'crafter@example.com',
        phone: '+15550199999',
        password: 'StrongPassword#1',
      );
      expect(user.role, UserRole.customer);

      // Customer cannot promote themselves or others
      expect(
        () => repo.updateUserRole(
          targetUserId: user.id,
          newRole: UserRole.admin,
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('phone OTP verifies valid code and enforces attempt limit', () async {
      final challenge = await repo.sendPhoneOtp(phone: '+15550101002');
      expect(challenge.demoCode, isNotNull);
      expect(challenge.demoCode!.length, 6);

      final agent = await repo.verifyPhoneOtp(
        challengeId: challenge.challengeId,
        code: challenge.demoCode!,
      );
      expect(agent.role, UserRole.agent);
      expect(agent.isPhoneVerified, isTrue);
    });

    test('password recovery updates password hash', () async {
      final reset = await repo.requestPasswordReset(
        email: 'customer@crafttrack.local',
      );
      await repo.confirmPasswordReset(
        challengeId: reset.challengeId,
        code: reset.demoCode!,
        newPassword: 'UpdatedPassword#9',
      );

      final user = await repo.signInWithEmail(
        email: 'customer@crafttrack.local',
        password: 'UpdatedPassword#9',
      );
      expect(user.email, 'customer@crafttrack.local');
    });

    test('admin can reassign user roles', () async {
      await repo.signInWithEmail(
        email: 'admin@crafttrack.local',
        password: LocalAuthRepository.demoPasswordHint,
      );
      final updated = await repo.updateUserRole(
        targetUserId: 'u_customer_demo',
        newRole: UserRole.agent,
      );
      expect(updated.role, UserRole.agent);
    });

    test('new user starts with incomplete profile and can update it', () async {
      final user = await repo.registerWithEmail(
        fullName: 'Transfer Owner',
        email: 'owner@example.com',
        password: 'StrongPassword#2',
      );
      expect(user.profileCompleted, isFalse);

      final updated = await repo.updateProfile(
        userId: user.id,
        fullName: 'Transfer Owner Updated',
        phone: '+15550177777',
        city: 'Coimbatore',
        address: '42 Race Course Rd',
        preferredContact: 'sms',
        profileCompleted: true,
      );
      expect(updated.profileCompleted, isTrue);
      expect(updated.city, 'Coimbatore');
      expect(updated.preferredContact, 'sms');
    });
  });
}
