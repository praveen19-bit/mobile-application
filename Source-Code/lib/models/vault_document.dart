import 'package:material_ui/material_ui.dart';

enum VaultDocCategory {
  rc('rc', 'RC', Icons.description_outlined, Color(0xFFF59E0B)),
  insurance('insurance', 'Insurance', Icons.shield_outlined, Color(0xFF60A5FA)),
  idProof('id_proof', 'ID Proof', Icons.badge_outlined, Color(0xFFA78BFA)),
  addressProof('address_proof', 'Address Proof', Icons.home_outlined, Color(0xFF34D399)),
  transferForm('transfer_form', 'Transfer Doc', Icons.swap_horiz_rounded, Color(0xFFF472B6));

  const VaultDocCategory(this.dbValue, this.label, this.icon, this.color);

  final String dbValue;
  final String label;
  final IconData icon;
  final Color color;

  static VaultDocCategory fromDb(String value) {
    return VaultDocCategory.values.firstWhere(
      (c) => c.dbValue == value,
      orElse: () => VaultDocCategory.transferForm,
    );
  }
}

enum VaultDocStatus {
  pending('pending', 'Pending', Color(0xFFF59E0B)),
  verified('verified', 'Verified', Color(0xFF34D399)),
  rejected('rejected', 'Rejected', Color(0xFFF87171));

  const VaultDocStatus(this.dbValue, this.label, this.color);

  final String dbValue;
  final String label;
  final Color color;

  static VaultDocStatus fromDb(String value) {
    return VaultDocStatus.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => VaultDocStatus.pending,
    );
  }
}

class VaultDocument {
  const VaultDocument({
    this.id,
    required this.title,
    required this.category,
    required this.fileName,
    required this.extension,
    required this.sizeBytes,
    required this.sha256Hash,
    this.linkedLabel = '',
    this.status = VaultDocStatus.pending,
    this.notes = '',
    this.hasFileData = false,
    required this.uploadedAt,
    required this.updatedAt,
  });

  static const Set<String> allowedExtensions = {'pdf', 'jpg', 'jpeg', 'png', 'webp'};
  static const int maxFileSizeBytes = 10 * 1024 * 1024; // 10 MB

  final int? id;
  final String title;
  final VaultDocCategory category;
  final String fileName;
  final String extension;
  final int sizeBytes;
  final String sha256Hash;
  final String linkedLabel;
  final VaultDocStatus status;
  final String notes;
  final bool hasFileData;
  final DateTime uploadedAt;
  final DateTime updatedAt;

  bool get isImage =>
      extension == 'jpg' ||
      extension == 'jpeg' ||
      extension == 'png' ||
      extension == 'webp';

  bool get isPdf => extension == 'pdf';

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  static String sanitizeFileName(String raw) {
    final base = raw.split(RegExp(r'[/\\]')).last;
    final cleaned = base
        .replaceAll('..', '_')
        .replaceAll(RegExp(r'[^\w.\- ]'), '_')
        .trim();
    return cleaned.isEmpty ? 'document' : cleaned;
  }

  VaultDocument copyWith({
    int? id,
    String? title,
    VaultDocCategory? category,
    String? fileName,
    String? extension,
    int? sizeBytes,
    String? sha256Hash,
    String? linkedLabel,
    VaultDocStatus? status,
    String? notes,
    bool? hasFileData,
    DateTime? uploadedAt,
    DateTime? updatedAt,
  }) {
    return VaultDocument(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      fileName: fileName ?? this.fileName,
      extension: extension ?? this.extension,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      sha256Hash: sha256Hash ?? this.sha256Hash,
      linkedLabel: linkedLabel ?? this.linkedLabel,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      hasFileData: hasFileData ?? this.hasFileData,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMetadataMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'category': category.dbValue,
      'file_name': fileName,
      'extension': extension,
      'size_bytes': sizeBytes,
      'sha256_hash': sha256Hash,
      'linked_label': linkedLabel,
      'status': status.dbValue,
      'notes': notes,
      'has_file_data': hasFileData ? 1 : 0,
      'uploaded_at': uploadedAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory VaultDocument.fromMap(Map<String, Object?> map) {
    final now = DateTime.now();
    return VaultDocument(
      id: (map['id'] as num?)?.toInt(),
      title: map['title'] as String? ?? 'Document',
      category: VaultDocCategory.fromDb(map['category'] as String? ?? 'transfer_form'),
      fileName: map['file_name'] as String? ?? 'document.pdf',
      extension: (map['extension'] as String? ?? 'pdf').toLowerCase(),
      sizeBytes: (map['size_bytes'] as num?)?.toInt() ?? 0,
      sha256Hash: map['sha256_hash'] as String? ?? '',
      linkedLabel: map['linked_label'] as String? ?? '',
      status: VaultDocStatus.fromDb(map['status'] as String? ?? 'pending'),
      notes: map['notes'] as String? ?? '',
      hasFileData: ((map['has_file_data'] as num?)?.toInt() ?? 0) == 1,
      uploadedAt: DateTime.tryParse(map['uploaded_at'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? now,
    );
  }
}
