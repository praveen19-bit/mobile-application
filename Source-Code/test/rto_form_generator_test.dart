import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:used_craft_track/models/party_profile.dart';
import 'package:used_craft_track/models/transfer_case.dart';
import 'package:used_craft_track/models/vehicle.dart';
import 'package:used_craft_track/services/rto_form_generator.dart';

void main() {
  final now = DateTime.now();
  final vehicle = Vehicle(
    id: 1,
    type: VehicleType.car,
    regNumber: 'MH12AB9044',
    make: 'Hyundai',
    model: 'i20 Sportz',
    year: 2021,
    rcNumber: 'RC-MH12-2021-44109',
    chassisNumber: 'MALBM51BLMM234567',
    engineNumber: 'G4LAEM4567890',
    ownerName: 'Rohan Mehta',
    rcStatus: RcStatus.verified,
    createdAt: now,
    updatedAt: now,
  );
  final seller = PartyProfile(
    id: 1,
    partyType: PartyType.seller,
    fullName: 'Rohan Mehta',
    phone: '+15550102200',
    city: 'Bengaluru',
    idDocType: IdDocType.pan,
    idDocNumber: 'ABCDE1234F',
    idDocStatus: DocVerificationStatus.verified,
    createdAt: now,
    updatedAt: now,
  );
  final buyer = PartyProfile(
    id: 2,
    partyType: PartyType.buyer,
    fullName: 'Maya Patel',
    phone: '+15550101001',
    city: 'Coimbatore',
    idDocType: IdDocType.aadhaar,
    idDocNumber: '482199007654',
    idDocStatus: DocVerificationStatus.verified,
    createdAt: now,
    updatedAt: now,
  );
  final tc = TransferCase(
    id: 1,
    applicationId: 'UCT-2026-40812',
    vehicleId: 1,
    vehicleLabel: 'MH12AB9044 · Hyundai i20 Sportz',
    buyerId: 2,
    buyerName: 'Maya Patel',
    sellerId: 1,
    sellerName: 'Rohan Mehta',
    rtoOffice: 'MH-12 Pune',
    transferType: TransferType.ownership,
    feeAmount: 2500,
    createdAt: now,
    updatedAt: now,
  );

  test('readiness passes when RC and both KYC profiles are verified', () {
    final readiness = RtoFormGenerator.checkReadiness(
      vehicle: vehicle,
      seller: seller,
      buyer: buyer,
    );
    expect(readiness.isFullyVerified, isTrue);
    expect(readiness.missingChecks, isEmpty);
  });

  test('generates valid PDF bytes for Form 29, Form 30, and Packet', () async {
    final f29 = await RtoFormGenerator.generateForm29(
      transferCase: tc,
      vehicle: vehicle,
      seller: seller,
      buyer: buyer,
    );
    final f30 = await RtoFormGenerator.generateForm30(
      transferCase: tc,
      vehicle: vehicle,
      seller: seller,
      buyer: buyer,
    );
    final packet = await RtoFormGenerator.generateApplicationPacket(
      transferCase: tc,
      vehicle: vehicle,
      seller: seller,
      buyer: buyer,
    );

    for (final bytes in [f29, f30, packet]) {
      expect(bytes.length, greaterThan(500));
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    }
  });
}
