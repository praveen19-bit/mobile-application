import 'package:material_ui/material_ui.dart';

enum PartyType {
  buyer('buyer', 'Buyer', Icons.shopping_bag_outlined, Color(0xFF60A5FA)),
  seller('seller', 'Seller', Icons.sell_outlined, Color(0xFFF59E0B)),
  both('both', 'Buyer & Seller', Icons.swap_horiz_rounded, Color(0xFF34D399));

  const PartyType(this.dbValue, this.label, this.icon, this.color);

  final String dbValue;
  final String label;
  final IconData icon;
  final Color color;

  static PartyType fromDb(String value) {
    return PartyType.values.firstWhere(
      (t) => t.dbValue == value,
      orElse: () => PartyType.buyer,
    );
  }
}

enum IdDocType {
  aadhaar('aadhaar', 'Aadhaar Card'),
  pan('pan', 'PAN Card'),
  drivingLicense('driving_license', 'Driving License'),
  passport('passport', 'Passport'),
  voterId('voter_id', 'Voter ID'),
  gst('gst', 'GST Certificate');

  const IdDocType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static IdDocType fromDb(String value) {
    return IdDocType.values.firstWhere(
      (t) => t.dbValue == value,
      orElse: () => IdDocType.aadhaar,
    );
  }
}

enum DocVerificationStatus {
  pending('pending', 'Pending', Color(0xFFF59E0B), Icons.schedule),
  verified('verified', 'Verified', Color(0xFF34D399), Icons.verified_outlined),
  rejected('rejected', 'Rejected', Color(0xFFF87171), Icons.cancel_outlined);

  const DocVerificationStatus(this.dbValue, this.label, this.color, this.icon);

  final String dbValue;
  final String label;
  final Color color;
  final IconData icon;

  static DocVerificationStatus fromDb(String value) {
    return DocVerificationStatus.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => DocVerificationStatus.pending,
    );
  }
}

class PartyProfile {
  const PartyProfile({
    this.id,
    required this.partyType,
    required this.fullName,
    required this.phone,
    this.email = '',
    this.addressLine = '',
    this.city = '',
    this.state = '',
    this.postalCode = '',
    this.idDocType = IdDocType.aadhaar,
    this.idDocNumber = '',
    this.idDocStatus = DocVerificationStatus.pending,
    this.idDocNote = '',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final PartyType partyType;
  final String fullName;
  final String phone;
  final String email;
  final String addressLine;
  final String city;
  final String state;
  final String postalCode;
  final IdDocType idDocType;
  final String idDocNumber;
  final DocVerificationStatus idDocStatus;
  final String idDocNote;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get fullAddress {
    final parts = [
      addressLine,
      city,
      state,
      postalCode,
    ].where((p) => p.trim().isNotEmpty).toList();
    return parts.join(', ');
  }

  /// Masks sensitive identity document numbers on overview lists.
  String get maskedDocNumber {
    final clean = idDocNumber.trim();
    if (clean.isEmpty) return 'Not provided';
    if (clean.length <= 4) return '••••';
    return '${'•' * (clean.length - 4)}${clean.substring(clean.length - 4)}';
  }

  PartyProfile copyWith({
    int? id,
    PartyType? partyType,
    String? fullName,
    String? phone,
    String? email,
    String? addressLine,
    String? city,
    String? state,
    String? postalCode,
    IdDocType? idDocType,
    String? idDocNumber,
    DocVerificationStatus? idDocStatus,
    String? idDocNote,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PartyProfile(
      id: id ?? this.id,
      partyType: partyType ?? this.partyType,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      addressLine: addressLine ?? this.addressLine,
      city: city ?? this.city,
      state: state ?? this.state,
      postalCode: postalCode ?? this.postalCode,
      idDocType: idDocType ?? this.idDocType,
      idDocNumber: idDocNumber ?? this.idDocNumber,
      idDocStatus: idDocStatus ?? this.idDocStatus,
      idDocNote: idDocNote ?? this.idDocNote,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'party_type': partyType.dbValue,
      'full_name': fullName,
      'phone': phone,
      'email': email,
      'address_line': addressLine,
      'city': city,
      'state': state,
      'postal_code': postalCode,
      'id_doc_type': idDocType.dbValue,
      'id_doc_number': idDocNumber,
      'id_doc_status': idDocStatus.dbValue,
      'id_doc_note': idDocNote,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory PartyProfile.fromMap(Map<String, Object?> map) {
    final now = DateTime.now();
    return PartyProfile(
      id: (map['id'] as num?)?.toInt(),
      partyType: PartyType.fromDb(map['party_type'] as String? ?? 'buyer'),
      fullName: map['full_name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      email: map['email'] as String? ?? '',
      addressLine: map['address_line'] as String? ?? '',
      city: map['city'] as String? ?? '',
      state: map['state'] as String? ?? '',
      postalCode: map['postal_code'] as String? ?? '',
      idDocType: IdDocType.fromDb(map['id_doc_type'] as String? ?? 'aadhaar'),
      idDocNumber: map['id_doc_number'] as String? ?? '',
      idDocStatus:
          DocVerificationStatus.fromDb(map['id_doc_status'] as String? ?? 'pending'),
      idDocNote: map['id_doc_note'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? now,
    );
  }
}
