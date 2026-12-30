import 'package:material_ui/material_ui.dart';

enum VehicleType {
  twoWheeler('two_wheeler', 'Two-Wheeler', Icons.two_wheeler_outlined, Color(0xFF60A5FA)),
  car('car', 'Car', Icons.directions_car_outlined, Color(0xFFF59E0B)),
  commercial('commercial', 'Commercial', Icons.local_shipping_outlined, Color(0xFF34D399));

  const VehicleType(this.dbValue, this.label, this.icon, this.color);

  final String dbValue;
  final String label;
  final IconData icon;
  final Color color;

  static VehicleType fromDb(String value) {
    return VehicleType.values.firstWhere(
      (t) => t.dbValue == value,
      orElse: () => VehicleType.car,
    );
  }
}

enum FuelType {
  petrol('petrol', 'Petrol'),
  diesel('diesel', 'Diesel'),
  electric('electric', 'Electric'),
  cng('cng', 'CNG'),
  hybrid('hybrid', 'Hybrid');

  const FuelType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static FuelType fromDb(String value) {
    return FuelType.values.firstWhere(
      (f) => f.dbValue == value,
      orElse: () => FuelType.petrol,
    );
  }
}

enum RcStatus {
  pending('pending', 'Pending RC', Color(0xFFF59E0B), Icons.schedule),
  verified('verified', 'Verified', Color(0xFF34D399), Icons.verified_outlined),
  flagged('flagged', 'Flagged', Color(0xFFF87171), Icons.error_outline);

  const RcStatus(this.dbValue, this.label, this.color, this.icon);

  final String dbValue;
  final String label;
  final Color color;
  final IconData icon;

  static RcStatus fromDb(String value) {
    return RcStatus.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => RcStatus.pending,
    );
  }
}

class Vehicle {
  const Vehicle({
    this.id,
    required this.type,
    required this.regNumber,
    required this.make,
    required this.model,
    required this.year,
    required this.rcNumber,
    required this.chassisNumber,
    required this.engineNumber,
    this.fuelType = FuelType.petrol,
    required this.ownerName,
    this.ownerPhone = '',
    this.rcExpiryDate,
    this.insuranceExpiryDate,
    this.rcStatus = RcStatus.pending,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final VehicleType type;
  final String regNumber;
  final String make;
  final String model;
  final int year;
  final String rcNumber;
  final String chassisNumber;
  final String engineNumber;
  final FuelType fuelType;
  final String ownerName;
  final String ownerPhone;
  final DateTime? rcExpiryDate;
  final DateTime? insuranceExpiryDate;
  final RcStatus rcStatus;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get displayName => '$make $model'.trim();

  bool get isRcExpired =>
      rcExpiryDate != null && rcExpiryDate!.isBefore(DateTime.now());

  bool get isRcExpiringSoon {
    if (rcExpiryDate == null || isRcExpired) return false;
    return rcExpiryDate!.difference(DateTime.now()).inDays <= 30;
  }

  Vehicle copyWith({
    int? id,
    VehicleType? type,
    String? regNumber,
    String? make,
    String? model,
    int? year,
    String? rcNumber,
    String? chassisNumber,
    String? engineNumber,
    FuelType? fuelType,
    String? ownerName,
    String? ownerPhone,
    DateTime? rcExpiryDate,
    DateTime? insuranceExpiryDate,
    RcStatus? rcStatus,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Vehicle(
      id: id ?? this.id,
      type: type ?? this.type,
      regNumber: regNumber ?? this.regNumber,
      make: make ?? this.make,
      model: model ?? this.model,
      year: year ?? this.year,
      rcNumber: rcNumber ?? this.rcNumber,
      chassisNumber: chassisNumber ?? this.chassisNumber,
      engineNumber: engineNumber ?? this.engineNumber,
      fuelType: fuelType ?? this.fuelType,
      ownerName: ownerName ?? this.ownerName,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      rcExpiryDate: rcExpiryDate ?? this.rcExpiryDate,
      insuranceExpiryDate: insuranceExpiryDate ?? this.insuranceExpiryDate,
      rcStatus: rcStatus ?? this.rcStatus,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'vehicle_type': type.dbValue,
      'reg_number': regNumber,
      'make': make,
      'model': model,
      'year': year,
      'rc_number': rcNumber,
      'chassis_number': chassisNumber,
      'engine_number': engineNumber,
      'fuel_type': fuelType.dbValue,
      'owner_name': ownerName,
      'owner_phone': ownerPhone,
      'rc_expiry_date': rcExpiryDate?.toIso8601String(),
      'insurance_expiry_date': insuranceExpiryDate?.toIso8601String(),
      'rc_status': rcStatus.dbValue,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Vehicle.fromMap(Map<String, Object?> map) {
    final now = DateTime.now();
    final rcExp = map['rc_expiry_date'] as String?;
    final insExp = map['insurance_expiry_date'] as String?;
    return Vehicle(
      id: (map['id'] as num?)?.toInt(),
      type: VehicleType.fromDb(map['vehicle_type'] as String? ?? 'car'),
      regNumber: map['reg_number'] as String? ?? '',
      make: map['make'] as String? ?? '',
      model: map['model'] as String? ?? '',
      year: (map['year'] as num?)?.toInt() ?? now.year,
      rcNumber: map['rc_number'] as String? ?? '',
      chassisNumber: map['chassis_number'] as String? ?? '',
      engineNumber: map['engine_number'] as String? ?? '',
      fuelType: FuelType.fromDb(map['fuel_type'] as String? ?? 'petrol'),
      ownerName: map['owner_name'] as String? ?? '',
      ownerPhone: map['owner_phone'] as String? ?? '',
      rcExpiryDate: rcExp != null && rcExp.isNotEmpty ? DateTime.tryParse(rcExp) : null,
      insuranceExpiryDate:
          insExp != null && insExp.isNotEmpty ? DateTime.tryParse(insExp) : null,
      rcStatus: RcStatus.fromDb(map['rc_status'] as String? ?? 'pending'),
      notes: map['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? now,
    );
  }
}
