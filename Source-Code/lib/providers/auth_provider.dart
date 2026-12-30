import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../services/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required AuthRepository repository,
    SharedPreferences? prefs,
  })  : _repository = repository,
        _prefs = prefs;

  static const String _onboardingKey = 'used_craft_track_onboarding_done_v1';

  final AuthRepository _repository;
  SharedPreferences? _prefs;

  bool _isInitializing = true;
  bool _isBusy = false;
  bool _onboardingCompleted = false;
  AppUser? _currentUser;
  List<AppUser> _users = [];
  String? _error;

  bool get isDemoMode => _repository.isDemoMode;
  bool get isInitializing => _isInitializing;
  bool get isBusy => _isBusy;
  bool get onboardingCompleted => _onboardingCompleted;
  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get needsProfileSetup =>
      _currentUser != null && !_currentUser!.profileCompleted;
  UserRole? get currentRole => _currentUser?.role;
  List<AppUser> get users => List.unmodifiable(_users);
  String? get error => _error;

  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();
    try {
      _prefs ??= await SharedPreferences.getInstance();
      _onboardingCompleted = _prefs?.getBool(_onboardingKey) ?? false;
      await _repository.initialize();
      _currentUser = await _repository.restoreSession();
      if (_currentUser?.role.canManageUsers == true) {
        _users = await _repository.listUsers();
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> completeOnboarding() async {
    _onboardingCompleted = true;
    notifyListeners();
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs?.setBool(_onboardingKey, true);
  }

  void replayOnboarding() {
    _onboardingCompleted = false;
    notifyListeners();
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<T?> _runAuth<T>(Future<T> Function() action) async {
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      return await action();
    } on AuthException catch (e) {
      _error = e.message;
      return null;
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final user = await _runAuth(
      () => _repository.signInWithEmail(email: email, password: password),
    );
    if (user == null) return false;
    _currentUser = user;
    if (user.role.canManageUsers) {
      _users = await _repository.listUsers();
    }
    notifyListeners();
    return true;
  }

  Future<bool> registerWithEmail({
    required String fullName,
    required String email,
    String phone = '',
    required String password,
  }) async {
    final user = await _runAuth(
      () => _repository.registerWithEmail(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
      ),
    );
    if (user == null) return false;
    _currentUser = user;
    notifyListeners();
    return true;
  }

  Future<OtpChallengeResult?> sendPhoneOtp({required String phone}) {
    return _runAuth(() => _repository.sendPhoneOtp(phone: phone));
  }

  Future<bool> verifyPhoneOtp({
    required String challengeId,
    required String code,
  }) async {
    final user = await _runAuth(
      () => _repository.verifyPhoneOtp(challengeId: challengeId, code: code),
    );
    if (user == null) return false;
    _currentUser = user;
    if (user.role.canManageUsers) {
      _users = await _repository.listUsers();
    }
    notifyListeners();
    return true;
  }

  Future<OtpChallengeResult?> requestPasswordReset({required String email}) {
    return _runAuth(() => _repository.requestPasswordReset(email: email));
  }

  Future<bool> confirmPasswordReset({
    required String challengeId,
    required String code,
    required String newPassword,
  }) async {
    final ok = await _runAuth(() async {
      await _repository.confirmPasswordReset(
        challengeId: challengeId,
        code: code,
        newPassword: newPassword,
      );
      return true;
    });
    return ok ?? false;
  }

  Future<void> signOut() async {
    await _repository.signOut();
    _currentUser = null;
    _users = [];
    _error = null;
    notifyListeners();
  }

  Future<bool> updateProfile({
    required String fullName,
    String phone = '',
    String city = '',
    String address = '',
    String preferredContact = 'email',
    bool profileCompleted = true,
  }) async {
    final current = _currentUser;
    if (current == null) return false;
    final updated = await _runAuth(
      () => _repository.updateProfile(
        userId: current.id,
        fullName: fullName,
        phone: phone,
        city: city,
        address: address,
        preferredContact: preferredContact,
        profileCompleted: profileCompleted,
      ),
    );
    if (updated == null) return false;
    _currentUser = updated;
    notifyListeners();
    return true;
  }

  // Admin user management
  Future<void> refreshUsers() async {
    if (_currentUser?.role.canManageUsers != true) return;
    _users = await _repository.listUsers();
    notifyListeners();
  }

  Future<String?> updateUserRole({
    required String targetUserId,
    required UserRole newRole,
  }) async {
    try {
      final updated = await _repository.updateUserRole(
        targetUserId: targetUserId,
        newRole: newRole,
      );
      if (_currentUser?.id == updated.id) {
        _currentUser = updated;
      }
      _users = await _repository.listUsers();
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }

  Future<String?> setUserActive({
    required String targetUserId,
    required bool isActive,
  }) async {
    try {
      await _repository.setUserActive(
        targetUserId: targetUserId,
        isActive: isActive,
      );
      _users = await _repository.listUsers();
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }
}
