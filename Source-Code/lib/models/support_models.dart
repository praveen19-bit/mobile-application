import 'package:material_ui/material_ui.dart';

enum TicketStatus {
  open('open', 'Open', Color(0xFF60A5FA)),
  inProgress('in_progress', 'In Progress', Color(0xFFF59E0B)),
  resolved('resolved', 'Resolved', Color(0xFF34D399)),
  closed('closed', 'Closed', Color(0xFF8C96A6));

  const TicketStatus(this.dbValue, this.label, this.color);

  final String dbValue;
  final String label;
  final Color color;

  static TicketStatus fromDb(String value) {
    return TicketStatus.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => TicketStatus.open,
    );
  }
}

enum TicketPriority {
  low('low', 'Low', Color(0xFF8C96A6)),
  normal('normal', 'Normal', Color(0xFF60A5FA)),
  high('high', 'High', Color(0xFFF87171));

  const TicketPriority(this.dbValue, this.label, this.color);

  final String dbValue;
  final String label;
  final Color color;

  static TicketPriority fromDb(String value) {
    return TicketPriority.values.firstWhere(
      (p) => p.dbValue == value,
      orElse: () => TicketPriority.normal,
    );
  }
}

class SupportTicket {
  const SupportTicket({
    this.id,
    required this.ticketNumber,
    required this.subject,
    required this.category,
    required this.description,
    required this.customerName,
    this.assignedAgentName = 'Devon Brooks',
    this.status = TicketStatus.open,
    this.priority = TicketPriority.normal,
    this.referenceId = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String ticketNumber;
  final String subject;
  final String category;
  final String description;
  final String customerName;
  final String assignedAgentName;
  final TicketStatus status;
  final TicketPriority priority;
  final String referenceId;
  final DateTime createdAt;
  final DateTime updatedAt;

  SupportTicket copyWith({
    int? id,
    String? ticketNumber,
    String? subject,
    String? category,
    String? description,
    String? customerName,
    String? assignedAgentName,
    TicketStatus? status,
    TicketPriority? priority,
    String? referenceId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SupportTicket(
      id: id ?? this.id,
      ticketNumber: ticketNumber ?? this.ticketNumber,
      subject: subject ?? this.subject,
      category: category ?? this.category,
      description: description ?? this.description,
      customerName: customerName ?? this.customerName,
      assignedAgentName: assignedAgentName ?? this.assignedAgentName,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      referenceId: referenceId ?? this.referenceId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'ticket_number': ticketNumber,
        'subject': subject,
        'category': category,
        'description': description,
        'customer_name': customerName,
        'assigned_agent_name': assignedAgentName,
        'status': status.dbValue,
        'priority': priority.dbValue,
        'reference_id': referenceId,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory SupportTicket.fromMap(Map<String, Object?> map) {
    final now = DateTime.now();
    return SupportTicket(
      id: (map['id'] as num?)?.toInt(),
      ticketNumber: map['ticket_number'] as String? ?? 'TKT-0000',
      subject: map['subject'] as String? ?? 'Support ticket',
      category: map['category'] as String? ?? 'General',
      description: map['description'] as String? ?? '',
      customerName: map['customer_name'] as String? ?? 'Customer',
      assignedAgentName: map['assigned_agent_name'] as String? ?? 'Agent',
      status: TicketStatus.fromDb(map['status'] as String? ?? 'open'),
      priority: TicketPriority.fromDb(map['priority'] as String? ?? 'normal'),
      referenceId: map['reference_id'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? now,
    );
  }
}

class ChatMessage {
  const ChatMessage({
    this.id,
    this.ticketId,
    required this.senderName,
    required this.senderRole,
    required this.text,
    this.attachmentName = '',
    this.attachmentExt = '',
    this.attachmentSizeBytes = 0,
    this.attachmentBase64 = '',
    required this.createdAt,
  });

  static const Set<String> allowedAttachmentExts = {
    'pdf',
    'jpg',
    'jpeg',
    'png',
    'webp',
    'txt',
  };
  static const int maxAttachmentBytes = 5 * 1024 * 1024; // 5 MB

  final int? id;
  final int? ticketId; // null => general customer-agent chat
  final String senderName;
  final String senderRole;
  final String text;
  final String attachmentName;
  final String attachmentExt;
  final int attachmentSizeBytes;
  final String attachmentBase64;
  final DateTime createdAt;

  bool get hasAttachment => attachmentName.isNotEmpty;

  String get formattedAttachmentSize {
    if (attachmentSizeBytes < 1024) return '$attachmentSizeBytes B';
    if (attachmentSizeBytes < 1024 * 1024) {
      return '${(attachmentSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(attachmentSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  ChatMessage copyWith({
    int? id,
    int? ticketId,
    String? senderName,
    String? senderRole,
    String? text,
    String? attachmentName,
    String? attachmentExt,
    int? attachmentSizeBytes,
    String? attachmentBase64,
    DateTime? createdAt,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      ticketId: ticketId ?? this.ticketId,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      text: text ?? this.text,
      attachmentName: attachmentName ?? this.attachmentName,
      attachmentExt: attachmentExt ?? this.attachmentExt,
      attachmentSizeBytes: attachmentSizeBytes ?? this.attachmentSizeBytes,
      attachmentBase64: attachmentBase64 ?? this.attachmentBase64,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'ticket_id': ticketId,
        'sender_name': senderName,
        'sender_role': senderRole,
        'text': text,
        'attachment_name': attachmentName,
        'attachment_ext': attachmentExt,
        'attachment_size_bytes': attachmentSizeBytes,
        'attachment_base64': attachmentBase64,
        'created_at': createdAt.toIso8601String(),
      };

  factory ChatMessage.fromMap(Map<String, Object?> map) {
    return ChatMessage(
      id: (map['id'] as num?)?.toInt(),
      ticketId: (map['ticket_id'] as num?)?.toInt(),
      senderName: map['sender_name'] as String? ?? 'User',
      senderRole: map['sender_role'] as String? ?? 'customer',
      text: map['text'] as String? ?? '',
      attachmentName: map['attachment_name'] as String? ?? '',
      attachmentExt: map['attachment_ext'] as String? ?? '',
      attachmentSizeBytes: (map['attachment_size_bytes'] as num?)?.toInt() ?? 0,
      attachmentBase64: map['attachment_base64'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class FaqItem {
  const FaqItem({
    required this.category,
    required this.question,
    required this.answer,
  });

  final String category;
  final String question;
  final String answer;

  static const List<FaqItem> defaults = [
    FaqItem(
      category: 'Forms & RC',
      question: 'Which forms are mandatory for ownership transfer?',
      answer:
          'Standard ownership transfer requires signed Form 29 (in duplicate) and Form 30 (Part I & II), original RC, valid insurance, PUC, and buyer/seller ID & address proofs. Generate printable PDFs directly inside any Transfer Case.',
    ),
    FaqItem(
      category: 'Inter-State NOC',
      question: 'What extra documents are needed for Inter-State transfer?',
      answer:
          'You will additionally need Form 28 (NOC in triplicate), NCRB police clearance report, and 3 pencil imprints of the chassis number. Check the Required Documents Matrix for state-specific rules.',
    ),
    FaqItem(
      category: 'RTO Visits',
      question: 'Can I reschedule or cancel a booked RTO slot?',
      answer:
          'Yes. Open RTO Visits & Calendar Slots, tap Reschedule to pick a new available date/time slot (with reminders updated automatically), or tap Cancel and optionally record a reason.',
    ),
    FaqItem(
      category: 'Payments',
      question: 'How do Razorpay receipts and refunds work?',
      answer:
          'Every completed payment generates an archival PDF receipt saved in the Document Vault. Eligible transactions support both partial and full refunds with reason tracking.',
    ),
    FaqItem(
      category: 'OCR & Security',
      question: 'Why was my uploaded document flagged for review?',
      answer:
          'Documents are flagged if they are blank/corrupted, below readability confidence, or when extracted plate/RC/VIN/ID numbers do not match the registered vehicle or buyer/seller profile.',
    ),
    FaqItem(
      category: 'Privacy',
      question: 'How are sensitive ID numbers protected?',
      answer:
          'Buyer/Seller ID numbers (Aadhaar, PAN, DL, Passport) are masked by default on list views and can be revealed explicitly on the detail screen. Uploads validate allowed file types and size caps with SHA-256 checksums.',
    ),
  ];
}
