import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:used_craft_track/core/constants/craft_constants.dart';
import 'package:used_craft_track/models/craft_item.dart';
import 'package:used_craft_track/models/craft_project.dart';
import 'package:used_craft_track/models/party_profile.dart';
import 'package:used_craft_track/models/rto_appointment.dart';
import 'package:used_craft_track/models/transfer_case.dart';
import 'package:used_craft_track/models/vault_document.dart';
import 'package:used_craft_track/models/vehicle.dart';
import 'package:used_craft_track/services/prefs_craft_repository.dart';

void main() {
  group('InMemoryCraftRepository', () {
    late InMemoryCraftRepository repo;

    setUp(() async {
      repo = InMemoryCraftRepository(seedSamples: false);
      await repo.initialize();
    });

    test('adds item and records added usage log', () async {
      final catId = repo.categories.first.id!;
      final now = DateTime.now();
      final created = await repo.addItem(
        CraftItem(
          name: 'Linen Ribbon Remnants',
          categoryId: catId,
          quantity: 4,
          unit: 'm',
          condition: CraftCondition.leftover,
          estimatedValue: 1.5,
          createdAt: now,
          updatedAt: now,
        ),
      );

      final snap = await repo.loadAll();
      expect(snap.items.length, 1);
      expect(snap.items.first.id, created.id);
      expect(snap.usageLogs.length, 1);
      expect(snap.usageLogs.first.action, UsageAction.added);
      expect(snap.usageLogs.first.quantityDelta, 4);
    });

    test('linking material deducts stock and returning restores stock', () async {
      final catId = repo.categories.first.id!;
      final now = DateTime.now();
      final item = await repo.addItem(
        CraftItem(
          name: 'Cotton Yarn',
          categoryId: catId,
          quantity: 5,
          unit: 'skeins',
          condition: CraftCondition.likeNew,
          createdAt: now,
          updatedAt: now,
        ),
      );
      final project = await repo.addProject(
        CraftProject(
          title: 'Crochet Coasters',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final link = await repo.addMaterialToProject(
        projectId: project.id!,
        craftItemId: item.id!,
        quantityUsed: 2,
        notes: 'Four coasters',
      );

      var snap = await repo.loadAll();
      expect(snap.items.first.quantity, 3);
      expect(snap.projectMaterials.length, 1);
      expect(snap.usageLogs.first.action, UsageAction.used);
      expect(snap.usageLogs.first.quantityDelta, -2);

      await repo.removeMaterialFromProject(link.id!, restoreStock: true);
      snap = await repo.loadAll();
      expect(snap.items.first.quantity, 5);
      expect(snap.projectMaterials, isEmpty);
      expect(snap.usageLogs.first.action, UsageAction.restocked);
    });

    test('prevents deleting category that still has items', () async {
      final catId = repo.categories.first.id!;
      final now = DateTime.now();
      await repo.addItem(
        CraftItem(
          name: 'Felt Squares',
          categoryId: catId,
          quantity: 3,
          unit: 'sheets',
          condition: CraftCondition.good,
          createdAt: now,
          updatedAt: now,
        ),
      );

      expect(
        () => repo.deleteCategory(catId),
        throwsA(isA<StateError>()),
      );
    });

    test('registers vehicle with RC details and rejects duplicate plate',
        () async {
      final now = DateTime.now();
      final created = await repo.addVehicle(
        Vehicle(
          type: VehicleType.commercial,
          regNumber: 'tn01ab1234',
          make: 'Tata',
          model: 'Ace EV',
          year: 2024,
          rcNumber: 'rc-tn01-999',
          chassisNumber: 'mat123456789',
          engineNumber: 'ev987654',
          fuelType: FuelType.electric,
          ownerName: 'Fleet Ops',
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(created.regNumber, 'TN01AB1234');
      expect(created.rcNumber, 'RC-TN01-999');

      expect(
        () => repo.addVehicle(
          created.copyWith(id: null, regNumber: 'TN01AB1234'),
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('creates transfer case with unique application ID', () async {
      final now = DateTime.now();
      final vehicle = await repo.addVehicle(
        Vehicle(
          type: VehicleType.car,
          regNumber: 'MH12ZZ1111',
          make: 'Hyundai',
          model: 'i20',
          year: 2022,
          rcNumber: 'RC-1111',
          chassisNumber: 'VIN111111',
          engineNumber: 'ENG111111',
          ownerName: 'Seller One',
          createdAt: now,
          updatedAt: now,
        ),
      );
      final seller = await repo.addParty(
        PartyProfile(
          partyType: PartyType.seller,
          fullName: 'Seller One',
          phone: '+15550101111',
          createdAt: now,
          updatedAt: now,
        ),
      );
      final buyer = await repo.addParty(
        PartyProfile(
          partyType: PartyType.buyer,
          fullName: 'Buyer Two',
          phone: '+15550102222',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final tc = await repo.addTransferCase(
        TransferCase(
          applicationId: 'UCT-2026-55555',
          vehicleId: vehicle.id!,
          vehicleLabel: '${vehicle.regNumber} · ${vehicle.displayName}',
          buyerId: buyer.id!,
          buyerName: buyer.fullName,
          sellerId: seller.id!,
          sellerName: seller.fullName,
          rtoOffice: 'MH-12 Pune',
          transferType: TransferType.ownership,
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(tc.applicationId, 'UCT-2026-55555');

      await repo.updateTransferCase(
        tc.copyWith(status: TransferCaseStatus.docsVerified),
        actorName: 'Agent A',
        stageNote: 'Docs checked',
      );
      await repo.updateTransferCase(
        tc.copyWith(status: TransferCaseStatus.rtoSubmitted),
        actorName: 'Agent A',
      );
      await repo.updateTransferCase(
        tc.copyWith(status: TransferCaseStatus.rtoProcessing),
        actorName: 'RTO Desk',
      );
      await repo.updateTransferCase(
        tc.copyWith(status: TransferCaseStatus.completed),
        actorName: 'Admin',
        stageNote: 'RC issued',
      );
      final snap = await repo.loadAll();
      final events =
          snap.transferEvents.where((e) => e.transferCaseId == tc.id).toList();
      expect(events.length, 5);
      expect(events.last.stage, TransferCaseStatus.completed);

      expect(
        () => repo.addTransferCase(tc.copyWith(id: null)),
        throwsA(isA<StateError>()),
      );
    });

    test('stores and retrieves vault document bytes separately from metadata',
        () async {
      final now = DateTime.now();
      final bytes = Uint8List.fromList([37, 80, 68, 70, 45, 49, 46, 55]);
      final doc = await repo.addDocument(
        VaultDocument(
          title: 'RC Copy Test',
          category: VaultDocCategory.rc,
          fileName: VaultDocument.sanitizeFileName('../unsafe/rc_copy.pdf'),
          extension: 'pdf',
          sizeBytes: bytes.length,
          sha256Hash: 'abc123',
          uploadedAt: now,
          updatedAt: now,
        ),
        bytes: bytes,
      );
      expect(doc.fileName, 'rc_copy.pdf');
      expect(doc.hasFileData, isTrue);

      final loaded = await repo.loadDocumentBytes(doc.id!);
      expect(loaded, bytes);

      await repo.deleteDocument(doc.id!);
      expect(await repo.loadDocumentBytes(doc.id!), isNull);
    });

    test('schedules, reschedules, and cancels RTO appointment', () async {
      final now = DateTime.now();
      final appt = await repo.addAppointment(
        RtoAppointment(
          applicationId: 'UCT-2026-99001',
          vehicleLabel: 'TN37CX4521 · Honda Activa',
          rtoOffice: 'TN-37 Coimbatore North',
          visitDate: now.add(const Duration(days: 1)),
          timeSlot: '10:30 AM',
          reminderEnabled: true,
          reminderMinutesBefore: 60,
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(appt.status, AppointmentStatus.scheduled);

      final rescheduled = await repo.updateAppointment(
        appt.copyWith(
          timeSlot: '02:00 PM',
          status: AppointmentStatus.rescheduled,
          rescheduleCount: 1,
        ),
      );
      expect(rescheduled.status, AppointmentStatus.rescheduled);
      expect(rescheduled.timeSlot, '02:00 PM');

      final cancelled = await repo.updateAppointment(
        rescheduled.copyWith(
          status: AppointmentStatus.cancelled,
          cancellationReason: 'Awaiting NOC',
          reminderEnabled: false,
        ),
      );
      expect(cancelled.status, AppointmentStatus.cancelled);
      expect(cancelled.reminderEnabled, isFalse);
    });
  });
}
