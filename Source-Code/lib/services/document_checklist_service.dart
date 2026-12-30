import 'package:material_ui/material_ui.dart';

import '../models/party_profile.dart';
import '../models/transfer_case.dart';
import '../models/vault_document.dart';
import '../models/vehicle.dart';

enum ChecklistStatus {
  completed('Completed', Color(0xFF34D399), Icons.check_circle),
  pendingReview('Pending Review', Color(0xFFF59E0B), Icons.schedule),
  actionRequired('Flagged', Color(0xFFF87171), Icons.error_outline),
  missing('Missing', Color(0xFF8C96A6), Icons.radio_button_unchecked);

  const ChecklistStatus(this.label, this.color, this.icon);

  final String label;
  final Color color;
  final IconData icon;
}

class RequiredDocumentItem {
  const RequiredDocumentItem({
    required this.key,
    required this.title,
    required this.reason,
    required this.category,
    required this.mandatory,
    required this.status,
    this.linkedDocTitle,
  });

  final String key;
  final String title;
  final String reason; // e.g. "Core", "Commercial", "Inter-State NOC", "Tamil Nadu (TN)"
  final VaultDocCategory category;
  final bool mandatory;
  final ChecklistStatus status;
  final String? linkedDocTitle;
}

class ChecklistSummary {
  const ChecklistSummary({
    required this.items,
    required this.stateCode,
    required this.stateLabel,
  });

  final List<RequiredDocumentItem> items;
  final String stateCode;
  final String stateLabel;

  int get total => items.length;
  int get completed =>
      items.where((i) => i.status == ChecklistStatus.completed).length;
  int get pendingReview =>
      items.where((i) => i.status == ChecklistStatus.pendingReview).length;
  int get missing =>
      items.where((i) => i.status == ChecklistStatus.missing).length;
  int get flagged =>
      items.where((i) => i.status == ChecklistStatus.actionRequired).length;
  double get completionRatio => total == 0 ? 1.0 : completed / total;
}

abstract final class DocumentChecklistService {
  static const Map<String, String> supportedStates = {
    'TN': 'Tamil Nadu',
    'MH': 'Maharashtra',
    'KA': 'Karnataka',
    'DL': 'Delhi NCR',
    'KL': 'Kerala',
    'OTHER': 'Other State / Standard',
  };

  static String inferStateCode(String rtoOffice) {
    final upper = rtoOffice.trim().toUpperCase();
    for (final code in ['TN', 'MH', 'KA', 'DL', 'KL']) {
      if (upper.startsWith('$code-') ||
          upper.startsWith('$code ') ||
          upper == code) {
        return code;
      }
    }
    return 'OTHER';
  }

  static ChecklistSummary buildChecklist({
    required VehicleType vehicleType,
    required TransferType transferType,
    required String rtoOffice,
    String? stateCodeOverride,
    Vehicle? vehicle,
    PartyProfile? seller,
    PartyProfile? buyer,
    TransferCase? transferCase,
    List<VaultDocument> vaultDocuments = const [],
  }) {
    final stateCode =
        stateCodeOverride ?? inferStateCode(rtoOffice);
    final stateLabel = supportedStates[stateCode] ?? 'Standard';

    // Match vault documents linked to this transfer case or vehicle plate.
    final plate = vehicle?.regNumber.toUpperCase() ?? '';
    final appId = transferCase?.applicationId.toUpperCase() ?? '';
    final relevantDocs = vaultDocuments.where((d) {
      final link = d.linkedLabel.toUpperCase();
      final title = d.title.toUpperCase();
      if (appId.isNotEmpty && (link.contains(appId) || title.contains(appId))) {
        return true;
      }
      if (plate.isNotEmpty && (link.contains(plate) || title.contains(plate))) {
        return true;
      }
      return appId.isEmpty && plate.isEmpty;
    }).toList();

    ChecklistStatus statusForVault(
      VaultDocCategory category, {
      String? keyword,
      bool? overrideVerified,
    }) {
      if (overrideVerified == true) return ChecklistStatus.completed;
      for (final d in relevantDocs) {
        if (d.category != category) continue;
        if (keyword != null &&
            !d.title.toLowerCase().contains(keyword.toLowerCase())) {
          continue;
        }
        return switch (d.status) {
          VaultDocStatus.verified => ChecklistStatus.completed,
          VaultDocStatus.pending => ChecklistStatus.pendingReview,
          VaultDocStatus.rejected => ChecklistStatus.actionRequired,
        };
      }
      return ChecklistStatus.missing;
    }

    String? matchedTitle(VaultDocCategory category, {String? keyword}) {
      for (final d in relevantDocs) {
        if (d.category != category) continue;
        if (keyword != null &&
            !d.title.toLowerCase().contains(keyword.toLowerCase())) {
          continue;
        }
        return d.title;
      }
      return null;
    }

    final items = <RequiredDocumentItem>[
      RequiredDocumentItem(
        key: 'rc',
        title: 'Original RC Book / Smart Card',
        reason: 'Core · ${vehicleType.label}',
        category: VaultDocCategory.rc,
        mandatory: true,
        status: statusForVault(
          VaultDocCategory.rc,
          overrideVerified: vehicle?.rcStatus == RcStatus.verified,
        ),
        linkedDocTitle: matchedTitle(VaultDocCategory.rc),
      ),
      RequiredDocumentItem(
        key: 'insurance',
        title: 'Valid Insurance Certificate',
        reason: 'Core',
        category: VaultDocCategory.insurance,
        mandatory: true,
        status: statusForVault(VaultDocCategory.insurance),
        linkedDocTitle: matchedTitle(VaultDocCategory.insurance),
      ),
      RequiredDocumentItem(
        key: 'seller_id',
        title: 'Seller ID Proof (PAN / Aadhaar / DL)',
        reason: 'Party KYC',
        category: VaultDocCategory.idProof,
        mandatory: true,
        status: statusForVault(
          VaultDocCategory.idProof,
          overrideVerified:
              seller?.idDocStatus == DocVerificationStatus.verified,
        ),
        linkedDocTitle: matchedTitle(VaultDocCategory.idProof),
      ),
      RequiredDocumentItem(
        key: 'buyer_id',
        title: 'Buyer ID Proof (PAN / Aadhaar / DL)',
        reason: 'Party KYC',
        category: VaultDocCategory.idProof,
        mandatory: true,
        status: statusForVault(
          VaultDocCategory.idProof,
          overrideVerified:
              buyer?.idDocStatus == DocVerificationStatus.verified,
        ),
        linkedDocTitle: matchedTitle(VaultDocCategory.idProof),
      ),
      RequiredDocumentItem(
        key: 'address',
        title: 'Buyer Address Proof (Utility / Voter / Passport)',
        reason: 'Core · RTO',
        category: VaultDocCategory.addressProof,
        mandatory: true,
        status: statusForVault(VaultDocCategory.addressProof),
        linkedDocTitle: matchedTitle(VaultDocCategory.addressProof),
      ),
      RequiredDocumentItem(
        key: 'puc',
        title: 'Valid PUC (Emission) Certificate',
        reason: vehicleType == VehicleType.twoWheeler
            ? 'Two-Wheeler Compliance'
            : 'Core Compliance',
        category: VaultDocCategory.transferForm,
        mandatory: true,
        status: statusForVault(VaultDocCategory.transferForm, keyword: 'puc'),
        linkedDocTitle: matchedTitle(VaultDocCategory.transferForm, keyword: 'puc'),
      ),
    ];

    // Transfer type specific forms
    switch (transferType) {
      case TransferType.ownership:
        items.add(
          RequiredDocumentItem(
            key: 'form_29_30',
            title: 'Signed Form 29 & Form 30',
            reason: 'Ownership Transfer',
            category: VaultDocCategory.transferForm,
            mandatory: true,
            status: statusForVault(
              VaultDocCategory.transferForm,
              keyword: '29',
            ),
            linkedDocTitle: matchedTitle(
              VaultDocCategory.transferForm,
              keyword: '29',
            ),
          ),
        );
      case TransferType.interStateNoc:
        items.addAll([
          RequiredDocumentItem(
            key: 'form_28',
            title: 'Form 28 (NOC in Triplicate)',
            reason: 'Inter-State NOC',
            category: VaultDocCategory.transferForm,
            mandatory: true,
            status: statusForVault(VaultDocCategory.transferForm, keyword: '28'),
          ),
          RequiredDocumentItem(
            key: 'ncrb',
            title: 'NCRB / Police Clearance Report',
            reason: 'Inter-State NOC',
            category: VaultDocCategory.transferForm,
            mandatory: true,
            status: statusForVault(VaultDocCategory.transferForm, keyword: 'ncrb'),
          ),
          RequiredDocumentItem(
            key: 'chassis_print',
            title: 'Chassis Number Pencil Imprint (x3)',
            reason: 'Inter-State NOC',
            category: VaultDocCategory.transferForm,
            mandatory: true,
            status: statusForVault(VaultDocCategory.transferForm, keyword: 'chassis'),
          ),
        ]);
      case TransferType.hypothecation:
        items.addAll([
          RequiredDocumentItem(
            key: 'form_35',
            title: 'Form 35 (Hypothecation Termination)',
            reason: 'Hypothecation Removal',
            category: VaultDocCategory.transferForm,
            mandatory: true,
            status: statusForVault(VaultDocCategory.transferForm, keyword: '35'),
          ),
          RequiredDocumentItem(
            key: 'bank_noc',
            title: 'Financier / Bank NOC Letter',
            reason: 'Hypothecation Removal',
            category: VaultDocCategory.transferForm,
            mandatory: true,
            status: statusForVault(VaultDocCategory.transferForm, keyword: 'noc'),
          ),
        ]);
      case TransferType.duplicateRc:
        items.addAll([
          RequiredDocumentItem(
            key: 'form_26',
            title: 'Form 26 (Duplicate RC Application)',
            reason: 'Duplicate RC',
            category: VaultDocCategory.transferForm,
            mandatory: true,
            status: statusForVault(VaultDocCategory.transferForm, keyword: '26'),
          ),
          RequiredDocumentItem(
            key: 'fir',
            title: 'Police FIR / Lost Document Affidavit',
            reason: 'Duplicate RC',
            category: VaultDocCategory.transferForm,
            mandatory: true,
            status: statusForVault(VaultDocCategory.transferForm, keyword: 'fir'),
          ),
        ]);
      case TransferType.permit:
        items.add(
          RequiredDocumentItem(
            key: 'permit_form',
            title: 'Permit Transfer / Authorization Form',
            reason: 'Commercial Permit',
            category: VaultDocCategory.transferForm,
            mandatory: true,
            status: statusForVault(VaultDocCategory.transferForm, keyword: 'permit'),
          ),
        );
    }

    // Vehicle type specific documents
    if (vehicleType == VehicleType.commercial) {
      items.addAll([
        RequiredDocumentItem(
          key: 'fitness',
          title: 'Commercial Fitness Certificate (FC)',
          reason: 'Commercial Vehicle',
          category: VaultDocCategory.rc,
          mandatory: true,
          status: statusForVault(VaultDocCategory.rc, keyword: 'fitness'),
        ),
        RequiredDocumentItem(
          key: 'road_tax',
          title: 'Road Tax / Permit Clearance Receipt',
          reason: 'Commercial Vehicle',
          category: VaultDocCategory.transferForm,
          mandatory: true,
          status: statusForVault(VaultDocCategory.transferForm, keyword: 'tax'),
        ),
      ]);
    }

    // State & RTO specific compliance requirements
    final stateDoc = switch (stateCode) {
      'TN' => RequiredDocumentItem(
          key: 'tn_rto',
          title: 'TN Parivahan Slot Receipt & Utility Proof',
          reason: 'State · Tamil Nadu ($rtoOffice)',
          category: VaultDocCategory.addressProof,
          mandatory: true,
          status: statusForVault(VaultDocCategory.addressProof, keyword: 'tn'),
        ),
      'MH' => RequiredDocumentItem(
          key: 'mh_rto',
          title: 'Vahan 4.0 e-Sign / Aadhaar Consent Slip',
          reason: 'State · Maharashtra ($rtoOffice)',
          category: VaultDocCategory.transferForm,
          mandatory: true,
          status: statusForVault(VaultDocCategory.transferForm, keyword: 'vahan'),
        ),
      'KA' => RequiredDocumentItem(
          key: 'ka_rto',
          title: 'Karnataka B-Extract & Tax Card',
          reason: 'State · Karnataka ($rtoOffice)',
          category: VaultDocCategory.rc,
          mandatory: true,
          status: statusForVault(VaultDocCategory.rc, keyword: 'extract'),
        ),
      'DL' => RequiredDocumentItem(
          key: 'dl_rto',
          title: 'HSRP Compliance & Delhi NCR PUC Slip',
          reason: 'State · Delhi NCR ($rtoOffice)',
          category: VaultDocCategory.transferForm,
          mandatory: true,
          status: statusForVault(VaultDocCategory.transferForm, keyword: 'hsrp'),
        ),
      _ => null,
    };
    if (stateDoc != null) items.add(stateDoc);

    return ChecklistSummary(
      items: items,
      stateCode: stateCode,
      stateLabel: stateLabel,
    );
  }
}
