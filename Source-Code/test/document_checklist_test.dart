import 'package:flutter_test/flutter_test.dart';
import 'package:used_craft_track/models/transfer_case.dart';
import 'package:used_craft_track/models/vault_document.dart';
import 'package:used_craft_track/models/vehicle.dart';
import 'package:used_craft_track/services/document_checklist_service.dart';

void main() {
  test('commercial inter-state NOC in KA adds state & type docs', () {
    final summary = DocumentChecklistService.buildChecklist(
      vehicleType: VehicleType.commercial,
      transferType: TransferType.interStateNoc,
      rtoOffice: 'KA-01 Bengaluru Central',
    );
    expect(summary.stateCode, 'KA');
    expect(summary.items.any((i) => i.key == 'form_28'), isTrue);
    expect(summary.items.any((i) => i.key == 'fitness'), isTrue);
    expect(summary.items.any((i) => i.key == 'ka_rto'), isTrue);
    expect(summary.completed, 0);
  });

  test('marks RC verified when linked vehicle RC is verified', () {
    final now = DateTime.now();
    final v = Vehicle(
      id: 1,
      type: VehicleType.twoWheeler,
      regNumber: 'TN37CX4521',
      make: 'Honda',
      model: 'Activa 6G',
      year: 2022,
      rcNumber: 'RC-TN37-88412',
      chassisNumber: 'VIN123',
      engineNumber: 'ENG123',
      ownerName: 'Maya Patel',
      rcStatus: RcStatus.verified,
      createdAt: now,
      updatedAt: now,
    );
    final summary = DocumentChecklistService.buildChecklist(
      vehicleType: VehicleType.twoWheeler,
      transferType: TransferType.ownership,
      rtoOffice: 'TN-37 Coimbatore North',
      vehicle: v,
      vaultDocuments: [
        VaultDocument(
          title: 'Insurance Policy',
          category: VaultDocCategory.insurance,
          fileName: 'ins.pdf',
          extension: 'pdf',
          sizeBytes: 1000,
          sha256Hash: 'x',
          linkedLabel: 'TN37CX4521',
          status: VaultDocStatus.pending,
          uploadedAt: now,
          updatedAt: now,
        ),
      ],
    );
    expect(
      summary.items.firstWhere((i) => i.key == 'rc').status,
      ChecklistStatus.completed,
    );
    expect(
      summary.items.firstWhere((i) => i.key == 'insurance').status,
      ChecklistStatus.pendingReview,
    );
  });
}
