import 'package:material_ui/material_ui.dart';

import 'app_user.dart';

enum AppPermission {
  browseCatalog('Browse catalog & submit requests'),
  viewOwnTransfers('View own transfer status'),
  manageInventory('Add / edit / adjust inventory'),
  registerVehicles('Register vehicles & edit RC details'),
  manageParties('Manage buyer / seller KYC profiles'),
  verifyDocuments('Verify / flag uploaded documents & OCR'),
  manageTransfers('Create / advance / assign transfer cases'),
  scheduleRto('Schedule / reschedule / cancel RTO visits'),
  issueRefunds('Process Razorpay partial / full refunds'),
  managePricing('Edit service pricing & GST %'),
  manageUsers('Assign roles & suspend / activate users'),
  viewAuditLogs('Inspect security audit logs & permissions'),
  exportReports('Export analytics PDF / CSV reports'),
  resetSystemData('Export JSON backup & reset studio data');

  const AppPermission(this.label);
  final String label;
}

abstract final class RolePermissions {
  static const Map<UserRole, Set<AppPermission>> matrix = {
    UserRole.customer: {
      AppPermission.browseCatalog,
      AppPermission.viewOwnTransfers,
    },
    UserRole.agent: {
      AppPermission.browseCatalog,
      AppPermission.viewOwnTransfers,
      AppPermission.manageInventory,
      AppPermission.registerVehicles,
      AppPermission.manageParties,
      AppPermission.verifyDocuments,
      AppPermission.manageTransfers,
      AppPermission.scheduleRto,
      AppPermission.exportReports,
    },
    UserRole.admin: {
      AppPermission.browseCatalog,
      AppPermission.viewOwnTransfers,
      AppPermission.manageInventory,
      AppPermission.registerVehicles,
      AppPermission.manageParties,
      AppPermission.verifyDocuments,
      AppPermission.manageTransfers,
      AppPermission.scheduleRto,
      AppPermission.issueRefunds,
      AppPermission.managePricing,
      AppPermission.manageUsers,
      AppPermission.viewAuditLogs,
      AppPermission.exportReports,
      AppPermission.resetSystemData,
    },
  };

  static bool hasPermission(UserRole? role, AppPermission permission) {
    if (role == null) return false;
    return matrix[role]?.contains(permission) ?? false;
  }
}

enum AuditSeverity {
  info('info', 'Info', Color(0xFF60A5FA), Icons.info_outline),
  warning('warning', 'Warning', Color(0xFFF59E0B), Icons.warning_amber_rounded),
  critical('critical', 'Critical', Color(0xFFF87171), Icons.gpp_bad_outlined);

  const AuditSeverity(this.dbValue, this.label, this.color, this.icon);

  final String dbValue;
  final String label;
  final Color color;
  final IconData icon;

  static AuditSeverity fromDb(String value) {
    return AuditSeverity.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => AuditSeverity.info,
    );
  }
}

class SecurityAuditLog {
  const SecurityAuditLog({
    this.id,
    required this.eventType,
    required this.actorName,
    required this.actorRole,
    required this.target,
    required this.detail,
    this.severity = AuditSeverity.info,
    required this.createdAt,
  });

  final int? id;
  final String eventType;
  final String actorName;
  final String actorRole;
  final String target;
  final String detail;
  final AuditSeverity severity;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'event_type': eventType,
        'actor_name': actorName,
        'actor_role': actorRole,
        'target': target,
        'detail': detail,
        'severity': severity.dbValue,
        'created_at': createdAt.toIso8601String(),
      };

  factory SecurityAuditLog.fromMap(Map<String, Object?> map) {
    return SecurityAuditLog(
      id: (map['id'] as num?)?.toInt(),
      eventType: map['event_type'] as String? ?? 'event',
      actorName: map['actor_name'] as String? ?? 'System',
      actorRole: map['actor_role'] as String? ?? 'system',
      target: map['target'] as String? ?? '',
      detail: map['detail'] as String? ?? '',
      severity: AuditSeverity.fromDb(map['severity'] as String? ?? 'info'),
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
