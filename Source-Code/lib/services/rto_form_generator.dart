import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/utils/formatters.dart';
import '../models/party_profile.dart';
import '../models/transfer_case.dart';
import '../models/vehicle.dart';

class PaperworkReadiness {
  const PaperworkReadiness({
    required this.rcVerified,
    required this.sellerKycVerified,
    required this.buyerKycVerified,
  });

  final bool rcVerified;
  final bool sellerKycVerified;
  final bool buyerKycVerified;

  bool get isFullyVerified =>
      rcVerified && sellerKycVerified && buyerKycVerified;

  List<String> get missingChecks => [
        if (!rcVerified) 'Vehicle RC not verified',
        if (!sellerKycVerified) 'Seller KYC pending',
        if (!buyerKycVerified) 'Buyer KYC pending',
      ];
}

abstract final class RtoFormGenerator {
  static PaperworkReadiness checkReadiness({
    required Vehicle? vehicle,
    required PartyProfile? seller,
    required PartyProfile? buyer,
  }) {
    return PaperworkReadiness(
      rcVerified: vehicle?.rcStatus == RcStatus.verified,
      sellerKycVerified: seller?.idDocStatus == DocVerificationStatus.verified,
      buyerKycVerified: buyer?.idDocStatus == DocVerificationStatus.verified,
    );
  }

  static Future<Uint8List> generateForm29({
    required TransferCase transferCase,
    required Vehicle? vehicle,
    required PartyProfile? seller,
    required PartyProfile? buyer,
  }) async {
    final readiness = checkReadiness(
      vehicle: vehicle,
      seller: seller,
      buyer: buyer,
    );
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildHeader(
              formCode: 'FORM 29',
              title: 'Notice of Transfer of Ownership of a Motor Vehicle',
              subtitle: 'Pursuant to Rule 55(1) of Central Motor Vehicles Rules',
              appId: transferCase.applicationId,
              isDraft: !readiness.isFullyVerified,
            ),
            pw.SizedBox(height: 14),
            pw.Text(
              'To: The Registering Authority, ${transferCase.rtoOffice}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
            ),
            pw.SizedBox(height: 10),
            pw.Text(
              'I/We, ${seller?.fullName ?? transferCase.sellerName}, residing at '
              '${_addrOrBlank(seller)}, hereby give notice that I/we have on '
              '${Formatters.shortDate(transferCase.createdAt)} sold and delivered '
              'the motor vehicle described below to:',
              style: const pw.TextStyle(fontSize: 10.5, lineSpacing: 3),
            ),
            pw.SizedBox(height: 12),
            _sectionBox('TRANSFEREE (BUYER) DETAILS', [
              _kv('Full Name', buyer?.fullName ?? transferCase.buyerName),
              _kv('Contact Phone', buyer?.phone ?? '—'),
              _kv('Address', _addrOrBlank(buyer)),
              _kv(
                'KYC Document',
                buyer != null
                    ? '${buyer.idDocType.label} (${buyer.maskedDocNumber}) — ${buyer.idDocStatus.label}'
                    : 'Pending',
              ),
            ]),
            pw.SizedBox(height: 12),
            _sectionBox('VEHICLE IDENTIFICATION DETAILS', [
              _kv('Registration Number', vehicle?.regNumber ?? transferCase.vehicleLabel),
              _kv('Class / Type', vehicle?.type.label ?? '—'),
              _kv('Make & Model', vehicle != null ? '${vehicle.displayName} (${vehicle.year})' : '—'),
              _kv('Fuel Type', vehicle?.fuelType.label ?? '—'),
              _kv('RC Certificate No.', vehicle?.rcNumber ?? '—'),
              _kv('Chassis No. (VIN)', vehicle?.chassisNumber ?? '—'),
              _kv('Engine No.', vehicle?.engineNumber ?? '—'),
            ]),
            pw.SizedBox(height: 12),
            pw.Text(
              'The Registration Certificate and valid Insurance Certificate have been '
              'handed over to the transferee. The vehicle is free from any '
              'encumbrance except as declared in accompanying documents.',
              style: const pw.TextStyle(fontSize: 9.8, lineSpacing: 2.5),
            ),
            pw.SizedBox(height: 28),
            _signatureRow('Signature of Transferor (Seller)', 'Signature of Witness'),
            pw.Spacer(),
            _footerNote(readiness),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static Future<Uint8List> generateForm30({
    required TransferCase transferCase,
    required Vehicle? vehicle,
    required PartyProfile? seller,
    required PartyProfile? buyer,
  }) async {
    final readiness = checkReadiness(
      vehicle: vehicle,
      seller: seller,
      buyer: buyer,
    );
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildHeader(
              formCode: 'FORM 30',
              title: 'Application for Intimation and Transfer of Ownership',
              subtitle: 'Pursuant to Rule 55(2) & (3) of Central Motor Vehicles Rules',
              appId: transferCase.applicationId,
              isDraft: !readiness.isFullyVerified,
            ),
            pw.SizedBox(height: 12),
            _sectionBox('PART I — FOR THE USE OF THE TRANSFEROR (SELLER)', [
              _kv('Transferor Name', seller?.fullName ?? transferCase.sellerName),
              _kv('Phone', seller?.phone ?? '—'),
              _kv('Address', _addrOrBlank(seller)),
              _kv('RTO Office', transferCase.rtoOffice),
              _kv('Transfer Type', transferCase.transferType.label),
              _kv('Date of Transfer', Formatters.shortDate(transferCase.createdAt)),
            ]),
            pw.SizedBox(height: 10),
            _sectionBox('PART II — FOR THE USE OF THE TRANSFEREE (BUYER)', [
              _kv('Transferee Name', buyer?.fullName ?? transferCase.buyerName),
              _kv('Phone', buyer?.phone ?? '—'),
              _kv('Address', _addrOrBlank(buyer)),
              _kv(
                'KYC Status',
                buyer != null
                    ? '${buyer.idDocType.label} — ${buyer.idDocStatus.label}'
                    : 'Pending',
              ),
            ]),
            pw.SizedBox(height: 10),
            _sectionBox('VEHICLE & DOCUMENT VALIDITY', [
              _kv('Registration Plate', vehicle?.regNumber ?? transferCase.vehicleLabel),
              _kv('RC Certificate No.', vehicle?.rcNumber ?? '—'),
              _kv('Chassis / VIN', vehicle?.chassisNumber ?? '—'),
              _kv('Engine No.', vehicle?.engineNumber ?? '—'),
              _kv(
                'RC Valid Until',
                vehicle?.rcExpiryDate != null
                    ? Formatters.shortDate(vehicle!.rcExpiryDate!)
                    : 'Not specified',
              ),
              _kv(
                'Insurance Valid Until',
                vehicle?.insuranceExpiryDate != null
                    ? Formatters.shortDate(vehicle!.insuranceExpiryDate!)
                    : 'Not specified',
              ),
              _kv('Notes / Hypothecation', transferCase.notes.isEmpty ? 'None declared' : transferCase.notes),
            ]),
            pw.SizedBox(height: 22),
            _signatureRow(
              'Signature of Transferor (Part I)',
              'Signature of Transferee (Part II)',
            ),
            pw.SizedBox(height: 18),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey500),
              ),
              child: pw.Text(
                'CONSENT OF FINANCIER (if vehicle is under hire-purchase / hypothecation): '
                'I/We have no objection to the transfer of ownership.\n\n'
                'Signature & Stamp of Financier: _______________________   Date: __________',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
            pw.Spacer(),
            _footerNote(readiness),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static Future<Uint8List> generateApplicationPacket({
    required TransferCase transferCase,
    required Vehicle? vehicle,
    required PartyProfile? seller,
    required PartyProfile? buyer,
  }) async {
    final readiness = checkReadiness(
      vehicle: vehicle,
      seller: seller,
      buyer: buyer,
    );
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildHeader(
              formCode: 'APPLICATION PACKET',
              title: 'Vehicle Transfer Summary & Verification Cover Sheet',
              subtitle: 'Used Craft Track · Consolidated RTO Filing Summary',
              appId: transferCase.applicationId,
              isDraft: !readiness.isFullyVerified,
            ),
            pw.SizedBox(height: 12),
            _sectionBox('CASE METADATA', [
              _kv('Application ID', transferCase.applicationId),
              _kv('Transfer Type', transferCase.transferType.label),
              _kv('Current Status', transferCase.status.label),
              _kv('Target RTO Office', transferCase.rtoOffice),
              _kv(
                'Service / RTO Fee',
                transferCase.feeAmount > 0
                    ? Formatters.currency(transferCase.feeAmount)
                    : 'Not specified',
              ),
              _kv('Created On', Formatters.shortDate(transferCase.createdAt)),
            ]),
            pw.SizedBox(height: 10),
            _sectionBox('VEHICLE RECORD', [
              _kv('Plate & Model', vehicle != null ? '${vehicle.regNumber} — ${vehicle.displayName}' : transferCase.vehicleLabel),
              _kv('RC Status', vehicle?.rcStatus.label ?? 'Unknown'),
              _kv('RC Certificate No.', vehicle?.rcNumber ?? '—'),
              _kv('Chassis / VIN', vehicle?.chassisNumber ?? '—'),
              _kv('Engine No.', vehicle?.engineNumber ?? '—'),
            ]),
            pw.SizedBox(height: 10),
            _sectionBox('VERIFICATION CHECKLIST', [
              _kv('Vehicle RC Verified', readiness.rcVerified ? 'YES' : 'PENDING'),
              _kv('Seller KYC Verified', readiness.sellerKycVerified ? 'YES' : 'PENDING'),
              _kv('Buyer KYC Verified', readiness.buyerKycVerified ? 'YES' : 'PENDING'),
              _kv('Form 29 Notice', 'Included / Ready to print'),
              _kv('Form 30 Intimation', 'Included / Ready to print'),
            ]),
            pw.SizedBox(height: 18),
            _signatureRow('Prepared By (Agent)', 'Authorized Reviewer / Admin'),
            pw.Spacer(),
            _footerNote(readiness),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static String _addrOrBlank(PartyProfile? p) {
    if (p == null || p.fullAddress.isEmpty) return '_______________________________';
    return p.fullAddress;
  }

  static pw.Widget _buildHeader({
    required String formCode,
    required String title,
    required String subtitle,
    required String appId,
    required bool isDraft,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey800, width: 1.5),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  formCode,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.amber800,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  subtitle,
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'App ID: $appId',
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 4),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: pw.BoxDecoration(
                  color: isDraft ? PdfColors.amber100 : PdfColors.green100,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  isDraft ? 'DRAFT — PENDING CHECKS' : 'VERIFIED RECORD',
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: isDraft ? PdfColors.amber900 : PdfColors.green900,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _sectionBox(String heading, List<pw.Widget> rows) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            heading,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey800,
            ),
          ),
          pw.SizedBox(height: 6),
          ...rows,
        ],
      ),
    );
  }

  static pw.Widget _kv(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 145,
            child: pw.Text(
              label,
              style: const pw.TextStyle(
                fontSize: 9.5,
                color: PdfColors.grey700,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _signatureRow(String leftLabel, String rightLabel) {
    return pw.Row(
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(height: 24),
              pw.Divider(color: PdfColors.grey700),
              pw.Text(leftLabel, style: const pw.TextStyle(fontSize: 9)),
            ],
          ),
        ),
        pw.SizedBox(width: 40),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(height: 24),
              pw.Divider(color: PdfColors.grey700),
              pw.Text(rightLabel, style: const pw.TextStyle(fontSize: 9)),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _footerNote(PaperworkReadiness readiness) {
    final warning = readiness.isFullyVerified
        ? 'All checked records (RC, Seller KYC, Buyer KYC) were marked verified at generation time.'
        : 'Pending before submission: ${readiness.missingChecks.join(', ')}.';
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Divider(color: PdfColors.grey400),
        pw.Text(
          '$warning\nGenerated by Used Craft Track on ${Formatters.shortDate(DateTime.now())}. '
          'Verify against your state RTO\'s current printed form revision before filing.',
          style: const pw.TextStyle(fontSize: 7.8, color: PdfColors.grey600),
        ),
      ],
    );
  }
}
