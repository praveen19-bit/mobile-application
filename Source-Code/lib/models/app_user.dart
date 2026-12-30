import 'package:material_ui/material_ui.dart';

enum UserRole {
  customer('customer', 'Customer', Color(0xFF60A5FA), Icons.person_outline),
  agent('agent', 'Agent', Color(0xFFF59E0B), Icons.support_agent_outlined),
  admin('admin', 'Admin', Color(0xFF34D399), Icons.admin_panel_settings_outlined);

  const UserRole(this.dbValue, this.label, this.color, this.icon);

  final String dbValue;
  final String label;
  final Color color;
  final IconData icon;

  bool get canManageInventory => this == UserRole.agent || this == UserRole.admin;
  bool get canProcessRequests => this == UserRole.agent || this == UserRole.admin;
  bool get canManageUsers => this == UserRole.admin;
  bool get canManageCategories => this == UserRole.admin;
  bool get canResetData => this == UserRole.admin;

  static UserRole fromDb(String value) {
    return UserRole.values.firstWhere(
      (r) => r.dbValue == value,
      orElse: () => UserRole.customer,
    );
  }
}

class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone = '',
    this.city = '',
    this.address = '',
    this.preferredContact = 'email',
    this.profileCompleted = true,
    required this.role,
    this.isActive = true,
    this.isEmailVerified = false,
    this.isPhoneVerified = false,
    required this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String city;
  final String address;
  final String preferredContact;
  final bool profileCompleted;
  final UserRole role;
  final bool isActive;
  final bool isEmailVerified;
  final bool isPhoneVerified;
  final DateTime createdAt;

  AppUser copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    String? city,
    String? address,
    String? preferredContact,
    bool? profileCompleted,
    UserRole? role,
    bool? isActive,
    bool? isEmailVerified,
    bool? isPhoneVerified,
    DateTime? createdAt,
  }) {
    return AppUser(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      address: address ?? this.address,
      preferredContact: preferredContact ?? this.preferredContact,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      isPhoneVerified: isPhoneVerified ?? this.isPhoneVerified,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'phone': phone,
      'city': city,
      'address': address,
      'preferred_contact': preferredContact,
      'profile_completed': profileCompleted,
      'role': role.dbValue,
      'is_active': isActive,
      'is_email_verified': isEmailVerified,
      'is_phone_verified': isPhoneVerified,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory AppUser.fromMap(Map<String, Object?> map) {
    return AppUser(
      id: map['id'] as String,
      fullName: map['full_name'] as String? ?? 'User',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      city: map['city'] as String? ?? '',
      address: map['address'] as String? ?? '',
      preferredContact: map['preferred_contact'] as String? ?? 'email',
      profileCompleted: (map['profile_completed'] as bool?) ?? true,
      role: UserRole.fromDb(map['role'] as String? ?? 'customer'),
      isActive: (map['is_active'] as bool?) ?? true,
      isEmailVerified: (map['is_email_verified'] as bool?) ?? false,
      isPhoneVerified: (map['is_phone_verified'] as bool?) ?? false,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class OtpChallengeResult {
  const OtpChallengeResult({
    required this.challengeId,
    required this.destination,
    required this.expiresAt,
    this.demoCode,
  });

  final String challengeId;
  final String destination;
  final DateTime expiresAt;

  /// Only populated by LocalAuthRepository in local demo mode.
  /// Production backends (Firebase/Supabase/Neon SMS webhook) keep this null.
  final String? demoCode;
}
