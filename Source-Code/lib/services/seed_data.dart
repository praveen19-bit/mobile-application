import '../core/constants/craft_constants.dart';
import '../models/category_model.dart';
import '../models/craft_item.dart';
import '../models/craft_project.dart';
import '../models/craft_request.dart';
import '../models/party_profile.dart';
import '../models/app_notification.dart';
import '../models/payment_transaction.dart';
import '../models/project_material.dart';
import '../models/rto_appointment.dart';
import '../models/support_models.dart';
import '../models/transfer_case.dart';
import '../models/usage_log.dart';
import '../models/vault_document.dart';
import '../models/vehicle.dart';

abstract final class SeedData {
  static List<CraftCategory> defaultCategories() {
    return const [
      CraftCategory(name: 'Fabric & Textiles', iconKey: 'fabric', colorValue: 0xFFB85D3B, isDefault: true),
      CraftCategory(name: 'Yarn & Thread', iconKey: 'yarn', colorValue: 0xFF6B5B7B, isDefault: true),
      CraftCategory(name: 'Paper & Card', iconKey: 'paper', colorValue: 0xFFC58B2A, isDefault: true),
      CraftCategory(name: 'Beads & Jewelry', iconKey: 'beads', colorValue: 0xFF1E7484, isDefault: true),
      CraftCategory(name: 'Wood & Tools', iconKey: 'wood', colorValue: 0xFF8A5A44, isDefault: true),
      CraftCategory(name: 'Paint & Dye', iconKey: 'paint', colorValue: 0xFF9C4A5E, isDefault: true),
      CraftCategory(name: 'Recycled & Misc', iconKey: 'recycle', colorValue: 0xFF4E6E58, isDefault: true),
    ];
  }

  static List<CraftItem> sampleItems(Map<String, int> categoryIds, DateTime now) {
    int idFor(String name) => categoryIds[name] ?? categoryIds.values.first;
    return [
      CraftItem(
        name: 'Indigo Denim Scraps',
        categoryId: idFor('Fabric & Textiles'),
        quantity: 3.5,
        unit: 'm',
        condition: CraftCondition.leftover,
        location: 'Shelf A · Bin 1',
        source: 'Upcycled old jeans',
        estimatedValue: 6.5,
        minThreshold: 1,
        notes: 'Great for patchwork totes and coasters.',
        createdAt: now.subtract(const Duration(days: 12)),
        updatedAt: now.subtract(const Duration(days: 2)),
      ),
      CraftItem(
        name: 'Merino Wool Yarn — Sage',
        categoryId: idFor('Yarn & Thread'),
        quantity: 2,
        unit: 'skeins',
        condition: CraftCondition.likeNew,
        location: 'Cube B · Drawer 2',
        source: 'Leftover from winter scarf',
        estimatedValue: 9.0,
        minThreshold: 2,
        notes: 'DK weight, soft finish.',
        createdAt: now.subtract(const Duration(days: 9)),
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
      CraftItem(
        name: 'Kraft Cardstock 250gsm',
        categoryId: idFor('Paper & Card'),
        quantity: 18,
        unit: 'sheets',
        condition: CraftCondition.good,
        location: 'Flat Drawer 1',
        source: 'Estate craft lot',
        estimatedValue: 0.45,
        minThreshold: 5,
        notes: 'A4 matte sheets, a few corners slightly creased.',
        createdAt: now.subtract(const Duration(days: 7)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      CraftItem(
        name: 'Assorted Glass Seed Beads',
        categoryId: idFor('Beads & Jewelry'),
        quantity: 1,
        unit: 'jars',
        condition: CraftCondition.good,
        location: 'Pegboard · Tray 4',
        source: 'Thrift store bundle',
        estimatedValue: 5.0,
        minThreshold: 1,
        notes: 'Amber, teal, and pearl mix.',
        createdAt: now.subtract(const Duration(days: 6)),
        updatedAt: now.subtract(const Duration(hours: 14)),
      ),
      CraftItem(
        name: 'Reclaimed Pine Offcuts',
        categoryId: idFor('Wood & Tools'),
        quantity: 6,
        unit: 'pcs',
        condition: CraftCondition.fair,
        location: 'Garage Rack C',
        source: 'Workshop leftover',
        estimatedValue: 2.5,
        minThreshold: 2,
        notes: 'Needs light sanding before staining.',
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now.subtract(const Duration(days: 3)),
      ),
      CraftItem(
        name: 'Terracotta Acrylic Paint',
        categoryId: idFor('Paint & Dye'),
        quantity: 1,
        unit: 'bottles',
        condition: CraftCondition.leftover,
        location: 'Paint Caddy',
        source: 'Half bottle from mural project',
        estimatedValue: 4.0,
        minThreshold: 1,
        notes: 'About 40% remaining, seal lid tightly.',
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      CraftItem(
        name: 'Vintage Brass Buttons',
        categoryId: idFor('Recycled & Misc'),
        quantity: 24,
        unit: 'pcs',
        condition: CraftCondition.likeNew,
        location: 'Shelf A · Tin 3',
        source: 'Flea market find',
        estimatedValue: 0.75,
        minThreshold: 6,
        notes: 'Matched set of 12 large and 12 small.',
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(hours: 3)),
      ),
    ];
  }

  static List<CraftProject> sampleProjects(DateTime now) {
    return [
      CraftProject(
        title: 'Patchwork Denim Tote',
        description: 'Upcycle leftover indigo denim panels with vintage brass button closure.',
        status: ProjectStatus.inProgress,
        dueDate: now.add(const Duration(days: 5)),
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(hours: 5)),
      ),
      CraftProject(
        title: 'Handmade Greeting Card Set',
        description: 'Stamp and bind 10 recycled kraft thank-you cards.',
        status: ProjectStatus.planned,
        dueDate: now.add(const Duration(days: 14)),
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(days: 2)),
      ),
      CraftProject(
        title: 'Painted Herb Planter Signs',
        description: 'Mini wooden markers finished with leftover terracotta acrylic.',
        status: ProjectStatus.completed,
        createdAt: now.subtract(const Duration(days: 10)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }

  static List<ProjectMaterial> sampleLinks(
    List<CraftProject> projects,
    List<CraftItem> items,
    DateTime now,
  ) {
    if (projects.isEmpty || items.length < 7) return const [];
    return [
      ProjectMaterial(
        projectId: projects[0].id!,
        craftItemId: items[0].id!,
        quantityUsed: 1.5,
        notes: 'Outer tote body & pocket panels',
        addedAt: now.subtract(const Duration(days: 2)),
      ),
      ProjectMaterial(
        projectId: projects[0].id!,
        craftItemId: items[6].id!,
        quantityUsed: 2,
        notes: 'Magnetic flap accents',
        addedAt: now.subtract(const Duration(days: 1)),
      ),
      ProjectMaterial(
        projectId: projects[2].id!,
        craftItemId: items[4].id!,
        quantityUsed: 4,
        notes: 'Cut into pointed stakes',
        addedAt: now.subtract(const Duration(days: 3)),
      ),
      ProjectMaterial(
        projectId: projects[2].id!,
        craftItemId: items[5].id!,
        quantityUsed: 0.5,
        notes: 'Two matte coats',
        addedAt: now.subtract(const Duration(days: 2)),
      ),
    ];
  }

  static List<UsageLog> sampleLogs(
    List<CraftItem> items,
    List<CraftProject> projects,
    DateTime now,
  ) {
    if (items.length < 7 || projects.length < 3) return const [];
    return [
      UsageLog(
        craftItemId: items[0].id,
        itemName: items[0].name,
        projectId: projects[0].id,
        projectTitle: projects[0].title,
        action: UsageAction.used,
        quantityDelta: -1.5,
        unit: items[0].unit,
        note: 'Cut outer tote panels',
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      UsageLog(
        craftItemId: items[6].id,
        itemName: items[6].name,
        action: UsageAction.added,
        quantityDelta: 24,
        unit: items[6].unit,
        note: 'Added flea market button tin',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      UsageLog(
        craftItemId: items[1].id,
        itemName: items[1].name,
        action: UsageAction.adjusted,
        quantityDelta: -1,
        unit: items[1].unit,
        note: 'Used one skein on cuff ribbing',
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      UsageLog(
        craftItemId: items[2].id,
        itemName: items[2].name,
        action: UsageAction.restocked,
        quantityDelta: 8,
        unit: items[2].unit,
        note: 'Sorted leftover paper bundle',
        createdAt: now.subtract(const Duration(days: 3)),
      ),
    ];
  }

  static List<CraftRequest> sampleRequests(List<CraftItem> items, DateTime now) {
    if (items.length < 7) return const [];
    return [
      CraftRequest(
        craftItemId: items[0].id!,
        itemName: items[0].name,
        unit: items[0].unit,
        quantityRequested: 1.0,
        customerId: 'u_customer_demo',
        customerName: 'Maya Patel',
        status: RequestStatus.pending,
        documentsVerified: false,
        missingDocs: 'RC Copy · Signed Form 29',
        note: 'Needed for weekend transfer & handover.',
        createdAt: now.subtract(const Duration(hours: 3)),
        updatedAt: now.subtract(const Duration(hours: 3)),
      ),
      CraftRequest(
        craftItemId: items[6].id!,
        itemName: items[6].name,
        unit: items[6].unit,
        quantityRequested: 6,
        customerId: 'u_customer_demo',
        customerName: 'Maya Patel',
        assignedAgentId: 'u_agent_demo',
        assignedAgentName: 'Devon Brooks',
        status: RequestStatus.approved,
        documentsVerified: false,
        missingDocs: 'Buyer ID verification',
        note: 'Approved pending final buyer ID scan.',
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 8)),
      ),
      CraftRequest(
        craftItemId: items[2].id!,
        itemName: items[2].name,
        unit: items[2].unit,
        quantityRequested: 4,
        customerId: 'u_customer_demo',
        customerName: 'Maya Patel',
        assignedAgentId: 'u_agent_demo',
        assignedAgentName: 'Devon Brooks',
        status: RequestStatus.fulfilled,
        documentsVerified: true,
        missingDocs: '',
        note: 'All transfer documents verified and completed.',
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(days: 2)),
      ),
    ];
  }

  static List<Vehicle> sampleVehicles(DateTime now) {
    return [
      Vehicle(
        type: VehicleType.twoWheeler,
        regNumber: 'TN37CX4521',
        make: 'Honda',
        model: 'Activa 6G',
        year: 2022,
        rcNumber: 'RC-TN37-2022-88412',
        chassisNumber: 'ME4JF507KNT123456',
        engineNumber: 'JF50ET9876543',
        fuelType: FuelType.petrol,
        ownerName: 'Maya Patel',
        ownerPhone: '+15550101001',
        rcExpiryDate: now.add(const Duration(days: 365 * 11)),
        insuranceExpiryDate: now.add(const Duration(days: 140)),
        rcStatus: RcStatus.verified,
        notes: 'Single owner scooter, Form 29 & 30 ready.',
        createdAt: now.subtract(const Duration(days: 8)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      Vehicle(
        type: VehicleType.car,
        regNumber: 'MH12AB9044',
        make: 'Hyundai',
        model: 'i20 Sportz',
        year: 2021,
        rcNumber: 'RC-MH12-2021-44109',
        chassisNumber: 'MALBM51BLMM234567',
        engineNumber: 'G4LAEM4567890',
        fuelType: FuelType.petrol,
        ownerName: 'Rohan Mehta',
        ownerPhone: '+15550102200',
        rcExpiryDate: now.add(const Duration(days: 365 * 10)),
        insuranceExpiryDate: now.add(const Duration(days: 22)),
        rcStatus: RcStatus.pending,
        notes: 'Awaiting original NOC & buyer ID verification.',
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
      Vehicle(
        type: VehicleType.commercial,
        regNumber: 'KA01AG7712',
        make: 'Tata',
        model: 'Ace Gold',
        year: 2020,
        rcNumber: 'RC-KA01-2020-33918',
        chassisNumber: 'MAT445123KPG67890',
        engineNumber: '275IDI0698765',
        fuelType: FuelType.diesel,
        ownerName: 'Apex Craft Logistics',
        ownerPhone: '+15550103300',
        rcExpiryDate: now.add(const Duration(days: 18)),
        insuranceExpiryDate: now.add(const Duration(days: 90)),
        rcStatus: RcStatus.pending,
        notes: 'Commercial fitness certificate renewal due soon.',
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
    ];
  }

  static List<PartyProfile> sampleParties(DateTime now) {
    return [
      PartyProfile(
        partyType: PartyType.seller,
        fullName: 'Rohan Mehta',
        phone: '+15550102200',
        email: 'rohan.mehta@example.com',
        addressLine: '18 MG Road, Indiranagar',
        city: 'Bengaluru',
        state: 'Karnataka',
        postalCode: '560038',
        idDocType: IdDocType.pan,
        idDocNumber: 'ABCDE1234F',
        idDocStatus: DocVerificationStatus.verified,
        idDocNote: 'Verified against original card',
        notes: 'Primary owner of MH12AB9044.',
        createdAt: now.subtract(const Duration(days: 6)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      PartyProfile(
        partyType: PartyType.buyer,
        fullName: 'Maya Patel',
        phone: '+15550101001',
        email: 'customer@crafttrack.local',
        addressLine: '42 Race Course Road',
        city: 'Coimbatore',
        state: 'Tamil Nadu',
        postalCode: '641018',
        idDocType: IdDocType.aadhaar,
        idDocNumber: '482199007654',
        idDocStatus: DocVerificationStatus.pending,
        idDocNote: 'Awaiting signed back copy',
        notes: 'Prefers SMS updates for handover.',
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(hours: 5)),
      ),
    ];
  }

  static List<TransferCase> sampleTransferCases(
    List<Vehicle> vehicles,
    List<PartyProfile> parties,
    DateTime now,
  ) {
    if (vehicles.length < 2 || parties.length < 2) return const [];
    return [
      TransferCase(
        applicationId: 'UCT-${now.year}-40812',
        vehicleId: vehicles[1].id!,
        vehicleLabel: '${vehicles[1].regNumber} · ${vehicles[1].displayName}',
        buyerId: parties[1].id!,
        buyerName: parties[1].fullName,
        sellerId: parties[0].id!,
        sellerName: parties[0].fullName,
        rtoOffice: 'MH-12 Pune',
        transferType: TransferType.ownership,
        status: TransferCaseStatus.docsVerified,
        feeAmount: 2500,
        notes: 'Form 29 & 30 signed; awaiting RTO slot.',
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(hours: 4)),
      ),
    ];
  }

  static List<VaultDocument> sampleVaultDocuments(DateTime now) {
    return [
      VaultDocument(
        title: 'RC Book — TN37CX4521',
        category: VaultDocCategory.rc,
        fileName: 'TN37CX4521_RC.pdf',
        extension: 'pdf',
        sizeBytes: 248320,
        sha256Hash: 'sample_rc_verified_checksum_01',
        linkedLabel: 'TN37CX4521 · Honda Activa 6G',
        status: VaultDocStatus.verified,
        notes: 'Front & back scanned copy.',
        hasFileData: false,
        uploadedAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      VaultDocument(
        title: 'Insurance Policy — MH12AB9044',
        category: VaultDocCategory.insurance,
        fileName: 'MH12AB9044_insurance.pdf',
        extension: 'pdf',
        sizeBytes: 412670,
        sha256Hash: 'sample_ins_checksum_02',
        linkedLabel: 'MH12AB9044 · Hyundai i20 Sportz',
        status: VaultDocStatus.pending,
        notes: 'Renewal due in 22 days.',
        hasFileData: false,
        uploadedAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
      VaultDocument(
        title: 'Signed Form 29 & 30',
        category: VaultDocCategory.transferForm,
        fileName: 'form_29_30_signed.pdf',
        extension: 'pdf',
        sizeBytes: 519200,
        sha256Hash: 'sample_form_checksum_03',
        linkedLabel: 'UCT-${now.year}-40812',
        status: VaultDocStatus.verified,
        notes: 'Ready for RTO submission.',
        hasFileData: false,
        uploadedAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 3)),
      ),
    ];
  }

  static List<RtoAppointment> sampleAppointments(DateTime now) {
    final visit = DateTime(now.year, now.month, now.day).add(const Duration(days: 2));
    return [
      RtoAppointment(
        applicationId: 'UCT-${now.year}-40812',
        vehicleLabel: 'MH12AB9044 · Hyundai i20 Sportz',
        rtoOffice: 'MH-12 Pune',
        visitDate: visit,
        timeSlot: '10:30 AM',
        reminderEnabled: true,
        reminderMinutesBefore: 60,
        status: AppointmentStatus.scheduled,
        counterNote: 'Counter 3 · Ownership Transfer Desk',
        createdAt: now.subtract(const Duration(hours: 5)),
        updatedAt: now.subtract(const Duration(hours: 5)),
      ),
    ];
  }

  static List<PaymentTransaction> samplePayments(DateTime now) {
    return [
      PaymentTransaction(
        orderId: 'order_sampleRzp001',
        paymentId: 'pay_sampleRzp001',
        receiptNumber: 'RCPT-${now.year}-10421',
        applicationId: 'UCT-${now.year}-40812',
        customerName: 'Maya Patel',
        serviceLabel: 'Ownership Transfer & RTO Filing',
        amountInr: 2500,
        method: PaymentMethod.upi,
        status: PaymentStatus.paid,
        isTestMode: true,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(days: 2)),
      ),
      PaymentTransaction(
        orderId: 'order_sampleRzp002',
        paymentId: 'pay_sampleRzp002',
        receiptNumber: 'RCPT-${now.year}-10422',
        applicationId: 'TN37CX4521',
        customerName: 'Maya Patel',
        serviceLabel: 'Document Verification & Courier',
        amountInr: 800,
        refundedAmountInr: 300,
        method: PaymentMethod.card,
        status: PaymentStatus.partiallyRefunded,
        refundId: 'rfnd_sampleRzp002',
        refundReason: 'Pickup waived (self-drop at RTO)',
        isTestMode: true,
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now.subtract(const Duration(days: 3)),
      ),
    ];
  }

  static List<AppNotification> sampleNotifications(DateTime now) {
    return [
      AppNotification(
        title: 'Documents Pending Verification',
        body: 'MH12AB9044 requires buyer ID & renewal insurance copy before RTO slot.',
        category: NotificationCategory.documents,
        channels: const [
          NotificationChannel.inApp,
          NotificationChannel.push,
          NotificationChannel.email,
        ],
        referenceId: 'MH12AB9044',
        deliveryNote: 'In-app delivered · Push/Email queued (connect backend)',
        isRead: false,
        createdAt: now.subtract(const Duration(minutes: 45)),
      ),
      AppNotification(
        title: 'Payment Received (₹2,500)',
        body: 'Razorpay payment pay_sampleRzp001 confirmed. Receipt RCPT-${now.year}-10421 ready.',
        category: NotificationCategory.payments,
        channels: const [
          NotificationChannel.inApp,
          NotificationChannel.sms,
          NotificationChannel.email,
        ],
        referenceId: 'RCPT-${now.year}-10421',
        deliveryNote: 'In-app delivered · SMS/Email queued (connect backend)',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      AppNotification(
        title: 'Upcoming RTO Appointment',
        body: 'MH-12 Pune · 10:30 AM slot in 2 days. Bring original RC & Form 29/30.',
        category: NotificationCategory.appointments,
        channels: const [
          NotificationChannel.inApp,
          NotificationChannel.push,
          NotificationChannel.sms,
        ],
        referenceId: 'UCT-${now.year}-40812',
        deliveryNote: 'In-app delivered · Push/SMS queued (connect backend)',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 6)),
      ),
      AppNotification(
        title: 'Transfer Stage Updated',
        body: 'UCT-${now.year}-40812 moved to Verification.',
        category: NotificationCategory.statusChange,
        channels: const [NotificationChannel.inApp, NotificationChannel.push],
        referenceId: 'UCT-${now.year}-40812',
        deliveryNote: 'In-app delivered · Push queued (connect backend)',
        isRead: true,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }

  static List<SupportTicket> sampleTickets(DateTime now) {
    return [
      SupportTicket(
        ticketNumber: 'TKT-${now.year}-2041',
        subject: 'Clarification on Form 28 NOC requirement',
        category: 'Documents',
        description:
            'Confirming whether original chassis pencil imprint is needed for MH-12 Pune filing.',
        customerName: 'Maya Patel',
        assignedAgentName: 'Devon Brooks',
        status: TicketStatus.inProgress,
        priority: TicketPriority.normal,
        referenceId: 'UCT-${now.year}-40812',
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
    ];
  }

  static List<ChatMessage> sampleChatMessages(DateTime now) {
    return [
      ChatMessage(
        senderName: 'Maya Patel',
        senderRole: 'customer',
        text: 'Hi Devon, I uploaded the signed Form 29 & 30. Is anything else needed before my MH-12 slot?',
        createdAt: now.subtract(const Duration(hours: 4)),
      ),
      ChatMessage(
        senderName: 'Devon Brooks',
        senderRole: 'agent',
        text: 'Thanks Maya! Please bring your original buyer ID and the renewed insurance copy on appointment day.',
        createdAt: now.subtract(const Duration(hours: 3, minutes: 40)),
      ),
    ];
  }
}
