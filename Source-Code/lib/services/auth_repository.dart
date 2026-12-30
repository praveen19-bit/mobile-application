import '../models/app_user.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Pluggable authentication & RBAC contract.
///
/// The default implementation [LocalAuthRepository] provides an offline demo
/// mode with salted password hashing and expiring CSPRNG OTP/reset codes.
/// Replace it with a FirebaseAuth, SupabaseAuth, or Neon Auth REST adapter
/// for production SMS delivery, email delivery, and server-side RBAC.
abstract class AuthRepository {
  bool get isDemoMode;

  Future<void> initialize();
  Future<AppUser?> restoreSession();

  // Email & password authentication
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  });

  /// Public sign-up always assigns [UserRole.customer].
  Future<AppUser> registerWithEmail({
    required String fullName,
    required String email,
    String phone = '',
    required String password,
  });

  // Phone OTP authentication
  Future<OtpChallengeResult> sendPhoneOtp({required String phone});
  Future<AppUser> verifyPhoneOtp({
    required String challengeId,
    required String code,
  });

  // Password recovery
  Future<OtpChallengeResult> requestPasswordReset({required String email});
  Future<void> confirmPasswordReset({
    required String challengeId,
    required String code,
    required String newPassword,
  });

  Future<void> signOut();

  // Profile setup & updates
  Future<AppUser> updateProfile({
    required String userId,
    required String fullName,
    String phone = '',
    String city = '',
    String address = '',
    String preferredContact = 'email',
    bool profileCompleted = true,
  });

  // Admin user & role management
  Future<List<AppUser>> listUsers();
  Future<AppUser> updateUserRole({
    required String targetUserId,
    required UserRole newRole,
  });
  Future<AppUser> setUserActive({
    required String targetUserId,
    required bool isActive,
  });
}
