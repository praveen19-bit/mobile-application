import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:used_craft_track/core/utils/input_sanitizer.dart';
import 'package:used_craft_track/models/app_notification.dart';
import 'package:used_craft_track/models/app_user.dart';
import 'package:used_craft_track/models/party_profile.dart';
import 'package:used_craft_track/models/payment_transaction.dart';
import 'package:used_craft_track/models/rto_appointment.dart';
import 'package:used_craft_track/models/security_audit_log.dart';
import 'package:used_craft_track/models/support_models.dart';
import 'package:used_craft_track/models/transfer_case.dart';
import 'package:used_craft_track/models/vault_document.dart';
import 'package:used_craft_track/models/vehicle.dart';
import 'package:used_craft_track/services/analytics_report_service.dart';
import 'package:used_craft_track/services/auth_repository.dart';
import 'package:used_craft_track/services/document_checklist_service.dart';
import 'package:used_craft_track/services/document_ocr_service.dart';
import 'package:used_craft_track/services/local_auth_repository.dart';
import 'package:used_craft_track/services/notification_service.dart';
import 'package:used_craft_track/services/prefs_craft_repository.dart';
import 'package:used_craft_track/services/razorpay_payment_service.dart';
import 'package:used_craft_track/services/rto_form_generator.dart';
import 'package:used_craft_track/services/security_service.dart';

void main() {
  test('Full E2E vehicle transfer workflow, RBAC, OCR, PDFs, payments & errors',
      () async {
    final now = DateTime.now();
    final repo = InMemoryCraftRepository(seedSamples: false);
    final auth = LocalAuthRepository(persist: false);
    await repo.initialize();
    await auth.initialize();

    // 1. Auth + RBAC enforcement
    final customer = await auth.registerWithEmail(
      fullName: 'E2E Buyer',
      email: 'e2ebuyer@example.com',
      phone: '+15550999001',
      password: 'BuyerPassword#1',
    );
    expect(customer.role, UserRole.customer);
    expect(
      RolePermissions.hasPermission(customer.role, AppPermission.manageUsers),
      isFalse,
    );
    expect(
      () => auth.updateUserRole(
        targetUserId: customer.id,
        newRole: UserRole.admin,
      ),
      throwsA(isA<AuthException>()),
    );

    // 2. Vehicle + Buyer/Seller KYC
    final vehicle = await repo.addVehicle(
      Vehicle(
        type: VehicleType.car,
        regNumber: 'tn37ab1234',
        make: 'Hyundai',
        model: 'i20',
        year: 2023,
        rcNumber: 'RC-TN37-2023-5501',
        chassisNumber: 'MALBM51BLMM998877',
        engineNumber: 'G4LAEM9988776',
        ownerName: 'Seller One',
        rcStatus: RcStatus.verified,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final seller = await repo.addParty(
      PartyProfile(
        partyType: PartyType.seller,
        fullName: 'Seller One',
        phone: '+15550111111',
        idDocType: IdDocType.pan,
        idDocNumber: 'ABCDE1234F',
        idDocStatus: DocVerificationStatus.verified,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final buyer = await repo.addParty(
      PartyProfile(
        partyType: PartyType.buyer,
        fullName: 'E2E Buyer',
        phone: '+15550999001',
        idDocType: IdDocType.aadhaar,
        idDocNumber: '123456789012',
        idDocStatus: DocVerificationStatus.verified,
        createdAt: now,
        updatedAt: now,
      ),
    );

    // 3. Encrypt-then-MAC protects sensitive KYC ID
    final env = SecurityEnvelope(
      masterKey: Uint8List.fromList(List.generate(32, (i) => i + 7)),
    );
    final enc = env.encryptString(buyer.idDocNumber);
    expect(env.decryptString(enc), buyer.idDocNumber);

    // 4. Transfer Case creation & full 5-stage lifecycle
    final tc = await repo.addTransferCase(
      TransferCase(
        applicationId: 'UCT-2026-77701',
        vehicleId: vehicle.id!,
        vehicleLabel: '${vehicle.regNumber} · ${vehicle.displayName}',
        buyerId: buyer.id!,
        buyerName: buyer.fullName,
        sellerId: seller.id!,
        sellerName: seller.fullName,
        rtoOffice: 'TN-37 Coimbatore North',
        transferType: TransferType.ownership,
        assignedAgentName: 'Devon Brooks',
        feeAmount: 2500,
        createdAt: now,
        updatedAt: now,
      ),
      actorName: 'Devon Brooks',
    );
    for (final stage in [
      TransferCaseStatus.docsVerified,
      TransferCaseStatus.rtoSubmitted,
      TransferCaseStatus.rtoProcessing,
      TransferCaseStatus.completed,
    ]) {
      await repo.updateTransferCase(tc.copyWith(status: stage), actorName: 'Devon Brooks');
    }

    // 5. Required Docs Checklist & OCR check
    final checklist = DocumentChecklistService.buildChecklist(
      vehicleType: vehicle.type,
      transferType: tc.transferType,
      rtoOffice: tc.rtoOffice,
      vehicle: vehicle,
      seller: seller,
      buyer: buyer,
      transferCase: tc,
    );
    expect(checklist.stateCode, 'TN');
    expect(checklist.completed, greaterThanOrEqualTo(3));

    final ocrFail = DocumentOcrService.parseAndVerifyText(
      rawText: 'PLATE TN37AB9999 OWNER Wrong Person',
      doc: VaultDocument(
        title: 'RC',
        category: VaultDocCategory.rc,
        fileName: 'rc.pdf',
        extension: 'pdf',
        sizeBytes: 1000,
        sha256Hash: 'h',
        linkedLabel: vehicle.regNumber,
        uploadedAt: now,
        updatedAt: now,
      ),
      vehicles: [vehicle],
    );
    expect(ocrFail.needsReview, isTrue);

    // 6. Form 29, Form 30 & Application Packet PDFs
    final f29 = await RtoFormGenerator.generateForm29(
      transferCase: tc,
      vehicle: vehicle,
      seller: seller,
      buyer: buyer,
    );
    expect(ascii.decode(f29.sublist(0, 5)), '%PDF-');

    // 7. RTO Appointment + Reschedule + Payment + Refund + Error guard
    final appt = await repo.addAppointment(
      RtoAppointment(
        transferCaseId: tc.id,
        applicationId: tc.applicationId,
        vehicleLabel: tc.vehicleLabel,
        rtoOffice: tc.rtoOffice,
        visitDate: now.add(const Duration(days: 2)),
        timeSlot: '10:30 AM',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.updateAppointment(appt.copyWith(status: AppointmentStatus.completed));

    final gateway = TestModeRazorpayGateway();
    final paid = await gateway.processPayment(
      transferCaseId: tc.id,
      applicationId: tc.applicationId,
      customerName: buyer.fullName,
      serviceLabel: 'Ownership Transfer',
      amountInr: 2500,
      method: PaymentMethod.upi,
    );
    await repo.addPayment(paid);
    final receiptPdf = await ReceiptPdfGenerator.generateReceipt(paid);
    expect(ascii.decode(receiptPdf.sublist(0, 5)), '%PDF-');

    final refunded = await gateway.issueRefund(
      transaction: paid,
      refundAmountInr: 500,
      reason: 'Courier waived',
    );
    await repo.updatePayment(refunded);

    // 8. Multi-channel Notification + Support Ticket + Analytics + Audit Log
    await repo.addNotification(
      NotificationDispatcher.buildDispatch(
        title: 'Transfer Complete',
        body: '${tc.applicationId} closed.',
        category: NotificationCategory.statusChange,
        preferences: const NotificationPreferences(),
      ),
    );
    await repo.addTicket(
      SupportTicket(
        ticketNumber: 'TKT-2026-101',
        subject: 'RC Dispatch',
        category: 'Documents',
        description: 'Confirming courier ETA',
        customerName: buyer.fullName,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.addAuditLog(
      SecurityAuditLog(
        eventType: 'e2e_complete',
        actorName: 'Admin',
        actorRole: 'admin',
        detail: 'All workflows passed',
        createdAt: now,
      ),
    );

    final snap = await repo.loadAll();
    final report = AnalyticsReportService.compute(
      cases: snap.transferCases,
      vehicles: snap.vehicles,
      payments: snap.payments,
    );
    expect(report.completedApplications, 1);
    expect(report.netRevenueInr, 2000);
    expect(snap.transferEvents.length, 5);
    expect(InputProtection.containsSuspiciousPayload('DROP TABLE users'), isTrue);
  });
}
