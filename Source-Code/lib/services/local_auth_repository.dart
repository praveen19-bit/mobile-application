import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import 'auth_repository.dart';

class _StoredUserRecord {
  _StoredUserRecord({
    required this.user,
    required this.salt,
    required this.passwordHash,
  });

  AppUser user;
  String salt;
  String passwordHash;

  Map<String, Object?> toMap() => {
        'user': user.toMap(),
        'salt': salt,
        'password_hash': passwordHash,
      };

  factory _StoredUserRecord.fromMap(Map<String, Object?> map) {
    return _StoredUserRecord(
      user: AppUser.fromMap(Map<String, Object?>.from(map['user']! as Map)),
      salt: map['salt'] as String? ?? '',
      passwordHash: map['password_hash'] as String? ?? '',
    );
  }
}

class _ActiveChallenge {
  _ActiveChallenge({
    required this.id,
    required this.userId,
    required this.destination,
    required this.codeHash,
    required this.salt,
    required this.expiresAt,
    required this.purpose,
    this.attempts = 0,
  });

  final String id;
  final String userId;
  final String destination;
  final String codeHash;
  final String salt;
  final DateTime expiresAt;
  final String purpose; // 'phone_otp' | 'password_reset'
  int attempts;
}

/// Offline demo implementation of [AuthRepository].
///
/// Uses CSPRNG salts, SHA-256 hashing, constant-time comparisons, 5-minute
/// OTP/reset expiry, 5-attempt lockout, and 30-second resend cooldowns.
/// Because there is no backend server, OTP and reset codes are returned via
/// [OtpChallengeResult.demoCode] for testing only.
class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository({SharedPreferences? prefs, bool persist = true})
      : _prefs = prefs,
        _persist = persist;

  static const String _usersKey = 'used_craft_track_auth_users_v1';
  static const String _sessionKey = 'used_craft_track_auth_session_v1';
  static const String demoPasswordHint = 'CraftDemo@123';
  static const Duration otpTtl = Duration(minutes: 5);
  static const Duration resendCooldown = Duration(seconds: 30);
  static const int maxAttempts = 5;

  final bool _persist;
  final Random _rng = Random.secure();
  SharedPreferences? _prefs;

  final List<_StoredUserRecord> _users = [];
  final Map<String, _ActiveChallenge> _challenges = {};
  final Map<String, DateTime> _lastSentAt = {};
  String? _currentUserId;

  @override
  bool get isDemoMode => true;

  @override
  Future<void> initialize() async {
    if (_persist) {
      _prefs ??= await SharedPreferences.getInstance();
      final rawUsers = _prefs!.getString(_usersKey);
      if (rawUsers != null && rawUsers.isNotEmpty) {
        final decoded = jsonDecode(rawUsers) as List<Object?>;
        _users
          ..clear()
          ..addAll(
            decoded.map(
              (e) => _StoredUserRecord.fromMap(Map<String, Object?>.from(e! as Map)),
            ),
          );
      }
      _currentUserId = _prefs!.getString(_sessionKey);
    }

    if (_users.isEmpty) {
      _seedDemoUsers();
      await _saveUsers();
    }
  }

  void _seedDemoUsers() {
    final now = DateTime.now();
    final demoAccounts = [
      (
        id: 'u_customer_demo',
        name: 'Maya Patel',
        email: 'customer@crafttrack.local',
        phone: '+15550101001',
        role: UserRole.customer,
      ),
      (
        id: 'u_agent_demo',
        name: 'Devon Brooks',
        email: 'agent@crafttrack.local',
        phone: '+15550101002',
        role: UserRole.agent,
      ),
      (
        id: 'u_admin_demo',
        name: 'Praveen Admin',
        email: 'admin@crafttrack.local',
        phone: '+15550101003',
        role: UserRole.admin,
      ),
    ];

    for (final acct in demoAccounts) {
      final salt = _generateSalt();
      _users.add(
        _StoredUserRecord(
          user: AppUser(
            id: acct.id,
            fullName: acct.name,
            email: acct.email,
            phone: acct.phone,
            role: acct.role,
            isActive: true,
            isEmailVerified: true,
            isPhoneVerified: true,
            createdAt: now,
          ),
          salt: salt,
          passwordHash: _hashSecret(demoPasswordHint, salt),
        ),
      );
    }
  }

  String _generateSalt() {
    final bytes = List<int>.generate(16, (_) => _rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _generateId(String prefix) {
    final bytes = List<int>.generate(12, (_) => _rng.nextInt(256));
    return '${prefix}_${base64UrlEncode(bytes)}';
  }

  String _generateSixDigitOtp() {
    final num = _rng.nextInt(900000) + 100000;
    return num.toString();
  }

  String _hashSecret(String secret, String salt) {
    var digest = utf8.encode('$salt::$secret');
    for (var i = 0; i < 64; i++) {
      digest = sha256.convert(digest).bytes;
    }
    return base64UrlEncode(digest);
  }

  bool _constantTimeEquals(String a, String b) {
    final bytesA = utf8.encode(a);
    final bytesB = utf8.encode(b);
    if (bytesA.length != bytesB.length) return false;
    var diff = 0;
    for (var i = 0; i < bytesA.length; i++) {
      diff |= bytesA[i] ^ bytesB[i];
    }
    return diff == 0;
  }

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  String _normalizePhone(String phone) {
    final cleaned = phone.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    return cleaned;
  }

  Future<void> _saveUsers() async {
    if (!_persist) return;
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setString(
      _usersKey,
      jsonEncode(_users.map((u) => u.toMap()).toList()),
    );
  }

  Future<void> _saveSession(String? userId) async {
    _currentUserId = userId;
    if (!_persist) return;
    _prefs ??= await SharedPreferences.getInstance();
    if (userId == null) {
      await _prefs!.remove(_sessionKey);
    } else {
      await _prefs!.setString(_sessionKey, userId);
    }
  }

  _StoredUserRecord? _findById(String id) {
    for (final record in _users) {
      if (record.user.id == id) return record;
    }
    return null;
  }

  _StoredUserRecord? _findByEmail(String email) {
    final normalized = _normalizeEmail(email);
    for (final record in _users) {
      if (_normalizeEmail(record.user.email) == normalized) return record;
    }
    return null;
  }

  _StoredUserRecord? _findByPhone(String phone) {
    final normalized = _normalizePhone(phone);
    for (final record in _users) {
      if (_normalizePhone(record.user.phone) == normalized) return record;
    }
    return null;
  }

  void _validatePasswordStrength(String password) {
    if (password.length < 8) {
      throw const AuthException('Password must be at least 8 characters long.');
    }
  }

  void _enforceCooldown(String key) {
    final last = _lastSentAt[key];
    if (last != null) {
      final elapsed = DateTime.now().difference(last);
      if (elapsed < resendCooldown) {
        final wait = (resendCooldown - elapsed).inSeconds + 1;
        throw AuthException('Please wait ${wait}s before requesting a new code.');
      }
    }
    _lastSentAt[key] = DateTime.now();
  }

  @override
  Future<AppUser?> restoreSession() async {
    final id = _currentUserId;
    if (id == null) return null;
    final record = _findById(id);
    if (record == null || !record.user.isActive) {
      await _saveSession(null);
      return null;
    }
    return record.user;
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final record = _findByEmail(email);
    if (record == null) {
      throw const AuthException('Invalid email or password.');
    }
    final expected = _hashSecret(password, record.salt);
    if (!_constantTimeEquals(expected, record.passwordHash)) {
      throw const AuthException('Invalid email or password.');
    }
    if (!record.user.isActive) {
      throw const AuthException('This account has been suspended by an admin.');
    }
    await _saveSession(record.user.id);
    return record.user;
  }

  @override
  Future<AppUser> registerWithEmail({
    required String fullName,
    required String email,
    String phone = '',
    required String password,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = _normalizeEmail(email);
    final cleanPhone = _normalizePhone(phone);

    if (cleanName.isEmpty) {
      throw const AuthException('Enter your full name.');
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(cleanEmail)) {
      throw const AuthException('Enter a valid email address.');
    }
    if (_findByEmail(cleanEmail) != null) {
      throw const AuthException('An account with this email already exists.');
    }
    if (cleanPhone.isNotEmpty) {
      if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(cleanPhone)) {
        throw const AuthException('Enter a valid phone number (e.g. +15550101001).');
      }
      if (_findByPhone(cleanPhone) != null) {
        throw const AuthException('That phone number is already linked to an account.');
      }
    }
    _validatePasswordStrength(password);

    final salt = _generateSalt();
    // Public registration strictly assigns Customer role (no self-elevation).
    final user = AppUser(
      id: _generateId('u'),
      fullName: cleanName,
      email: cleanEmail,
      phone: cleanPhone,
      role: UserRole.customer,
      profileCompleted: false,
      isActive: true,
      isEmailVerified: true,
      isPhoneVerified: false,
      createdAt: DateTime.now(),
    );

    _users.add(
      _StoredUserRecord(
        user: user,
        salt: salt,
        passwordHash: _hashSecret(password, salt),
      ),
    );
    await _saveUsers();
    await _saveSession(user.id);
    return user;
  }

  @override
  Future<OtpChallengeResult> sendPhoneOtp({required String phone}) async {
    final cleanPhone = _normalizePhone(phone);
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(cleanPhone)) {
      throw const AuthException('Enter a valid phone number with country code (e.g. +15550101001).');
    }
    final record = _findByPhone(cleanPhone);
    if (record == null) {
      throw const AuthException('No account found for this phone number.');
    }
    if (!record.user.isActive) {
      throw const AuthException('This account has been suspended by an admin.');
    }

    _enforceCooldown('otp:$cleanPhone');

    final code = _generateSixDigitOtp();
    final salt = _generateSalt();
    final challengeId = _generateId('otp');
    final expiresAt = DateTime.now().add(otpTtl);

    _challenges[challengeId] = _ActiveChallenge(
      id: challengeId,
      userId: record.user.id,
      destination: cleanPhone,
      codeHash: _hashSecret(code, salt),
      salt: salt,
      expiresAt: expiresAt,
      purpose: 'phone_otp',
    );

    return OtpChallengeResult(
      challengeId: challengeId,
      destination: cleanPhone,
      expiresAt: expiresAt,
      demoCode: code,
    );
  }

  @override
  Future<AppUser> verifyPhoneOtp({
    required String challengeId,
    required String code,
  }) async {
    final challenge = _challenges[challengeId];
    if (challenge == null || challenge.purpose != 'phone_otp') {
      throw const AuthException('OTP session expired. Request a new code.');
    }
    if (DateTime.now().isAfter(challenge.expiresAt)) {
      _challenges.remove(challengeId);
      throw const AuthException('This OTP has expired. Request a new code.');
    }
    if (challenge.attempts >= maxAttempts) {
      _challenges.remove(challengeId);
      throw const AuthException('Too many invalid attempts. Request a new code.');
    }

    challenge.attempts++;
    final candidateHash = _hashSecret(code.trim(), challenge.salt);
    if (!_constantTimeEquals(candidateHash, challenge.codeHash)) {
      final remaining = maxAttempts - challenge.attempts;
      if (remaining <= 0) {
        _challenges.remove(challengeId);
        throw const AuthException('Too many invalid attempts. Request a new code.');
      }
      throw AuthException('Incorrect OTP code. $remaining attempt(s) left.');
    }

    _challenges.remove(challengeId);
    final record = _findById(challenge.userId);
    if (record == null || !record.user.isActive) {
      throw const AuthException('Account is no longer available.');
    }
    record.user = record.user.copyWith(isPhoneVerified: true);
    await _saveUsers();
    await _saveSession(record.user.id);
    return record.user;
  }

  @override
  Future<OtpChallengeResult> requestPasswordReset({required String email}) async {
    final cleanEmail = _normalizeEmail(email);
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(cleanEmail)) {
      throw const AuthException('Enter a valid email address.');
    }
    final record = _findByEmail(cleanEmail);
    if (record == null) {
      throw const AuthException('No account registered with that email.');
    }

    _enforceCooldown('reset:$cleanEmail');

    final code = _generateSixDigitOtp();
    final salt = _generateSalt();
    final challengeId = _generateId('rst');
    final expiresAt = DateTime.now().add(otpTtl);

    _challenges[challengeId] = _ActiveChallenge(
      id: challengeId,
      userId: record.user.id,
      destination: cleanEmail,
      codeHash: _hashSecret(code, salt),
      salt: salt,
      expiresAt: expiresAt,
      purpose: 'password_reset',
    );

    return OtpChallengeResult(
      challengeId: challengeId,
      destination: cleanEmail,
      expiresAt: expiresAt,
      demoCode: code,
    );
  }

  @override
  Future<void> confirmPasswordReset({
    required String challengeId,
    required String code,
    required String newPassword,
  }) async {
    final challenge = _challenges[challengeId];
    if (challenge == null || challenge.purpose != 'password_reset') {
      throw const AuthException('Reset session expired. Request a new code.');
    }
    if (DateTime.now().isAfter(challenge.expiresAt)) {
      _challenges.remove(challengeId);
      throw const AuthException('Reset code expired. Request a new code.');
    }
    if (challenge.attempts >= maxAttempts) {
      _challenges.remove(challengeId);
      throw const AuthException('Too many invalid attempts. Request a new code.');
    }

    _validatePasswordStrength(newPassword);

    challenge.attempts++;
    final candidateHash = _hashSecret(code.trim(), challenge.salt);
    if (!_constantTimeEquals(candidateHash, challenge.codeHash)) {
      final remaining = maxAttempts - challenge.attempts;
      if (remaining <= 0) {
        _challenges.remove(challengeId);
        throw const AuthException('Too many invalid attempts. Request a new code.');
      }
      throw AuthException('Incorrect recovery code. $remaining attempt(s) left.');
    }

    final record = _findById(challenge.userId);
    if (record == null) {
      throw const AuthException('Account not found.');
    }
    final newSalt = _generateSalt();
    record.salt = newSalt;
    record.passwordHash = _hashSecret(newPassword, newSalt);
    _challenges.remove(challengeId);
    await _saveUsers();
  }

  @override
  Future<void> signOut() async {
    await _saveSession(null);
  }

  @override
  Future<AppUser> updateProfile({
    required String userId,
    required String fullName,
    String phone = '',
    String city = '',
    String address = '',
    String preferredContact = 'email',
    bool profileCompleted = true,
  }) async {
    final record = _findById(userId);
    if (record == null) {
      throw const AuthException('Account not found.');
    }
    final cleanName = fullName.trim();
    if (cleanName.isEmpty) {
      throw const AuthException('Full name cannot be empty.');
    }
    final cleanPhone = _normalizePhone(phone);
    if (cleanPhone.isNotEmpty) {
      if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(cleanPhone)) {
        throw const AuthException('Enter a valid phone number (e.g. +15550101001).');
      }
      final existingPhone = _findByPhone(cleanPhone);
      if (existingPhone != null && existingPhone.user.id != userId) {
        throw const AuthException('That phone number is already in use.');
      }
    }

    record.user = record.user.copyWith(
      fullName: cleanName,
      phone: cleanPhone,
      city: city.trim(),
      address: address.trim(),
      preferredContact: preferredContact,
      profileCompleted: profileCompleted,
    );
    await _saveUsers();
    return record.user;
  }

  @override
  Future<List<AppUser>> listUsers() async {
    return _users.map((r) => r.user).toList()
      ..sort((a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()));
  }

  @override
  Future<AppUser> updateUserRole({
    required String targetUserId,
    required UserRole newRole,
  }) async {
    final actor = _currentUserId != null ? _findById(_currentUserId!)?.user : null;
    if (actor == null || !actor.role.canManageUsers) {
      throw const AuthException('Admin permissions required to change roles.');
    }
    final record = _findById(targetUserId);
    if (record == null) {
      throw const AuthException('User not found.');
    }
    record.user = record.user.copyWith(role: newRole);
    await _saveUsers();
    return record.user;
  }

  @override
  Future<AppUser> setUserActive({
    required String targetUserId,
    required bool isActive,
  }) async {
    final actor = _currentUserId != null ? _findById(_currentUserId!)?.user : null;
    if (actor == null || !actor.role.canManageUsers) {
      throw const AuthException('Admin permissions required to update accounts.');
    }
    if (actor.id == targetUserId && !isActive) {
      throw const AuthException('You cannot suspend your own admin account.');
    }
    final record = _findById(targetUserId);
    if (record == null) {
      throw const AuthException('User not found.');
    }
    record.user = record.user.copyWith(isActive: isActive);
    await _saveUsers();
    return record.user;
  }
}
