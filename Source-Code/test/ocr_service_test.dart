import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:used_craft_track/models/party_profile.dart';
import 'package:used_craft_track/models/vault_document.dart';
import 'package:used_craft_track/models/vehicle.dart';
import 'package:used_craft_track/services/document_ocr_service.dart';

void main() {
  final now = DateTime.now();
  final doc = VaultDocument(
    title: 'RC Scan',
    category: VaultDocCategory.rc,
    fileName: 'rc.pdf',
    extension: 'pdf',
    sizeBytes: 1024,
    sha256Hash: 'abc',
    linkedLabel: 'TN37CX4521 · Honda Activa 6G',
    uploadedAt: now,
    updatedAt: now,
  );

  final vehicle = Vehicle(
    id: 1,
    type: VehicleType.twoWheeler,
    regNumber: 'TN37CX4521',
    make: 'Honda',
    model: 'Activa 6G',
    year: 2022,
    rcNumber: 'RC-TN37-2022-88412',
    chassisNumber: 'ME4JF507KNT123456',
    engineNumber: 'JF50ET9876543',
    ownerName: 'Maya Patel',
    createdAt: now,
    updatedAt: now,
  );

  test('extracts matching vehicle RC fields cleanly', () {
    final result = DocumentOcrService.parseAndVerifyText(
      rawText:
          'PLATE TN37CX4521 RC-TN37-2022-88412 CHASSIS ME4JF507KNT123456 ENGINE JF50ET9876543 OWNER Maya Patel',
      doc: doc,
      vehicles: [vehicle],
    );
    expect(result.extractedPlate, 'TN37CX4521');
    expect(result.extractedRcNumber, 'RC-TN37-2022-88412');
    expect(result.extractedVin, 'ME4JF507KNT123456');
    expect(result.extractedEngineNumber, 'JF50ET9876543');
    expect(result.needsReview, isFalse);
  });

  test('flags plate and VIN mismatches for review', () {
    final result = DocumentOcrService.parseAndVerifyText(
      rawText:
          'PLATE TN37CX9999 RC-TN37-2022-88412 CHASSIS WRONGVIN999999 OWNER Maya Patel',
      doc: doc,
      vehicles: [vehicle],
    );
    expect(result.needsReview, isTrue);
    expect(result.mismatches.length, greaterThanOrEqualTo(2));
  });

  test('flags corrupt or tiny files as unreadable', () {
    final result = DocumentOcrService.scanDocument(
      doc: doc.copyWith(extension: 'jpg'),
      bytes: Uint8List.fromList([0, 1, 2, 3, 4]),
    );
    expect(result.isUnreadable, isTrue);
    expect(result.needsReview, isTrue);
  });

  test('flags KYC ID mismatch against buyer profile', () {
    final party = PartyProfile(
      id: 1,
      partyType: PartyType.buyer,
      fullName: 'Maya Patel',
      phone: '+15550101001',
      idDocType: IdDocType.pan,
      idDocNumber: 'ABCDE1234F',
      createdAt: now,
      updatedAt: now,
    );
    final result = DocumentOcrService.parseAndVerifyText(
      rawText: 'OWNER Maya Patel PAN ZZZZZ9999Z',
      doc: doc.copyWith(linkedLabel: 'Maya Patel'),
      parties: [party],
    );
    expect(result.mismatches.any((m) => m.field == 'Identity document #'), isTrue);
  });
}
