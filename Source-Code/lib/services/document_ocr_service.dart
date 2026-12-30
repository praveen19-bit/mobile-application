import 'dart:convert';
import 'dart:typed_data';

import '../models/party_profile.dart';
import '../models/vault_document.dart';
import '../models/vehicle.dart';

class OcrMismatch {
  const OcrMismatch({
    required this.field,
    required this.expected,
    required this.found,
    required this.reason,
  });

  final String field;
  final String expected;
  final String found;
  final String reason;
}

class OcrExtractionResult {
  const OcrExtractionResult({
    required this.rawText,
    this.extractedPlate,
    this.extractedRcNumber,
    this.extractedVin,
    this.extractedEngineNumber,
    this.extractedOwnerName,
    this.extractedIdNumber,
    required this.confidence,
    required this.isUnreadable,
    this.unreadableReason,
    this.mismatches = const [],
    required this.scannedAt,
  });

  final String rawText;
  final String? extractedPlate;
  final String? extractedRcNumber;
  final String? extractedVin;
  final String? extractedEngineNumber;
  final String? extractedOwnerName;
  final String? extractedIdNumber;
  final double confidence; // 0.0 to 1.0
  final bool isUnreadable;
  final String? unreadableReason;
  final List<OcrMismatch> mismatches;
  final DateTime scannedAt;

  bool get needsReview => isUnreadable || mismatches.isNotEmpty;

  bool get hasAnyField =>
      extractedPlate != null ||
      extractedRcNumber != null ||
      extractedVin != null ||
      extractedEngineNumber != null ||
      extractedOwnerName != null ||
      extractedIdNumber != null;
}

/// Pluggable OCR extraction & cross-check service.
///
/// Extracts structured RC, plate, VIN/chassis, engine, owner, and KYC ID
/// fields from text, verifies readability, and flags mismatches against
/// registered [Vehicle] and [PartyProfile] records.
///
/// Plug in a Google ML Kit (`google_mlkit_text_recognition`) or Cloud Vision
/// adapter via [parseAndVerifyText] for camera/scanned image OCR in production.
abstract final class DocumentOcrService {
  static final RegExp _plateRegex = RegExp(
    r'\b([A-Z]{2}[ -]?\d{1,2}[ -]?[A-Z]{1,3}[ -]?\d{4})\b',
  );
  static final RegExp _rcRegex = RegExp(
    r'\b(RC[-/ ]?[A-Z0-9]{2,6}[-/ ]?\d{2,6}[-/ ]?[A-Z0-9]{2,8})\b',
    caseSensitive: false,
  );
  static final RegExp _vinRegex = RegExp(
    r'(?:VIN|CHASSIS(?:\s*NO\.?)?)[:\s#-]*([A-HJ-NPR-Z0-9]{8,17})',
    caseSensitive: false,
  );
  static final RegExp _engineRegex = RegExp(
    r'(?:ENGINE(?:\s*NO\.?)?|ENG)[:\s#-]*([A-Z0-9]{6,17})',
    caseSensitive: false,
  );
  static final RegExp _ownerRegex = RegExp(
    r'(?:OWNER(?:\s*NAME)?|NAME)[:\s#-]*([A-Za-z][A-Za-z .]{2,40})',
    caseSensitive: false,
  );
  static final RegExp _panRegex = RegExp(r'\b([A-Z]{5}\d{4}[A-Z])\b');
  static final RegExp _aadhaarRegex = RegExp(r'\b(\d{4}\s?\d{4}\s?\d{4})\b');

  /// Runs local OCR analysis on document bytes (or optional [overrideText]
  /// supplied by an external/native OCR engine).
  static OcrExtractionResult scanDocument({
    required VaultDocument doc,
    Uint8List? bytes,
    String? overrideText,
    List<Vehicle> vehicles = const [],
    List<PartyProfile> parties = const [],
  }) {
    final now = DateTime.now();

    if (overrideText != null && overrideText.trim().isNotEmpty) {
      return parseAndVerifyText(
        rawText: overrideText,
        doc: doc,
        vehicles: vehicles,
        parties: parties,
        scannedAt: now,
      );
    }

    if (bytes == null || bytes.isEmpty) {
      return OcrExtractionResult(
        rawText: '',
        confidence: 0.0,
        isUnreadable: true,
        unreadableReason: 'No file data available to scan. Upload a valid file first.',
        scannedAt: now,
      );
    }

    // Very small files are likely blank, corrupt, or low-resolution captures.
    if (bytes.length < 120) {
      return OcrExtractionResult(
        rawText: '',
        confidence: 0.12,
        isUnreadable: true,
        unreadableReason:
            'File is too small (${bytes.length} B) to contain legible document text.',
        scannedAt: now,
      );
    }

    // Validate common image magic headers before assuming readability.
    if (doc.isImage && !_hasValidImageSignature(bytes)) {
      return OcrExtractionResult(
        rawText: '',
        confidence: 0.08,
        isUnreadable: true,
        unreadableReason:
            'Image header appears corrupted or unsupported. Please re-upload a clear scan.',
        scannedAt: now,
      );
    }

    // Extract readable ASCII/UTF-8 text strings embedded inside PDFs or text-bearing files.
    final decodedText = _extractEmbeddedText(bytes);
    if (decodedText.length < 12) {
      return OcrExtractionResult(
        rawText: decodedText,
        confidence: doc.isImage ? 0.35 : 0.25,
        isUnreadable: true,
        unreadableReason: doc.isImage
            ? 'No embedded text found in image. Connect ML Kit / Cloud OCR or paste text to verify.'
            : 'PDF appears scanned/image-only or unreadable. Re-upload a clearer PDF or paste OCR text.',
        scannedAt: now,
      );
    }

    return parseAndVerifyText(
      rawText: decodedText,
      doc: doc,
      vehicles: vehicles,
      parties: parties,
      scannedAt: now,
    );
  }

  /// Parses structured details from OCR text and cross-checks against records.
  static OcrExtractionResult parseAndVerifyText({
    required String rawText,
    required VaultDocument doc,
    List<Vehicle> vehicles = const [],
    List<PartyProfile> parties = const [],
    DateTime? scannedAt,
  }) {
    final now = scannedAt ?? DateTime.now();
    final normalized = rawText.replaceAll('\r', ' ').trim();
    final upper = normalized.toUpperCase();

    final plateMatch = _plateRegex.firstMatch(upper);
    final rcMatch = _rcRegex.firstMatch(normalized);
    final vinMatch = _vinRegex.firstMatch(normalized);
    final engMatch = _engineRegex.firstMatch(normalized);
    final ownerMatch = _ownerRegex.firstMatch(normalized);
    final panMatch = _panRegex.firstMatch(upper);
    final aadhaarMatch = _aadhaarRegex.firstMatch(normalized);

    final plate = plateMatch?.group(1)?.replaceAll(RegExp(r'[\s-]'), '');
    final rcNumber = rcMatch?.group(1)?.toUpperCase().replaceAll(' ', '-');
    final vin = vinMatch?.group(1)?.toUpperCase();
    final engine = engMatch?.group(1)?.toUpperCase();
    final owner = ownerMatch?.group(1)?.trim();
    final idNumber = panMatch?.group(1) ??
        aadhaarMatch?.group(1)?.replaceAll(' ', '');

    // Compute readability & field confidence heuristically.
    final alphaNumCount = RegExp(r'[A-Za-z0-9]').allMatches(normalized).length;
    final noiseRatio = normalized.isEmpty
        ? 1.0
        : 1.0 - (alphaNumCount / normalized.length);
    var fieldScore = 0;
    if (plate != null) fieldScore++;
    if (rcNumber != null) fieldScore++;
    if (vin != null) fieldScore++;
    if (engine != null) fieldScore++;
    if (owner != null) fieldScore++;
    if (idNumber != null) fieldScore++;

    final confidence = (0.35 + (fieldScore * 0.12) - (noiseRatio * 0.35))
        .clamp(0.05, 0.99);
    final isUnreadable =
        normalized.length < 12 || (fieldScore == 0 && confidence < 0.5);

    String? unreadableReason;
    if (normalized.length < 12) {
      unreadableReason = 'Extracted text is too short to verify.';
    } else if (fieldScore == 0 && confidence < 0.5) {
      unreadableReason =
          'Low readability (${(confidence * 100).round()}% confidence). No recognizable RC/ID fields found.';
    }

    // Cross-check against linked vehicle or party profiles.
    final mismatches = <OcrMismatch>[];
    final linkedUpper = doc.linkedLabel.toUpperCase();

    Vehicle? matchedVehicle;
    for (final v in vehicles) {
      final vPlate = v.regNumber.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
      if (linkedUpper.contains(vPlate) ||
          (plate != null && vPlate == plate) ||
          (rcNumber != null &&
              v.rcNumber.toUpperCase().replaceAll(' ', '') ==
                  rcNumber.replaceAll(' ', ''))) {
        matchedVehicle = v;
        break;
      }
    }

    if (matchedVehicle != null) {
      final expectedPlate =
          matchedVehicle.regNumber.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
      if (plate != null && plate != expectedPlate) {
        mismatches.add(
          OcrMismatch(
            field: 'Registration plate',
            expected: matchedVehicle.regNumber,
            found: plate,
            reason: 'OCR plate does not match registered vehicle record.',
          ),
        );
      }
      if (rcNumber != null &&
          matchedVehicle.rcNumber.isNotEmpty &&
          rcNumber.replaceAll('-', '') !=
              matchedVehicle.rcNumber.toUpperCase().replaceAll('-', '')) {
        mismatches.add(
          OcrMismatch(
            field: 'RC number',
            expected: matchedVehicle.rcNumber,
            found: rcNumber,
            reason: 'Certificate number differs from registered vehicle.',
          ),
        );
      }
      if (vin != null &&
          matchedVehicle.chassisNumber.isNotEmpty &&
          vin != matchedVehicle.chassisNumber.toUpperCase()) {
        mismatches.add(
          OcrMismatch(
            field: 'Chassis / VIN',
            expected: matchedVehicle.chassisNumber,
            found: vin,
            reason: 'Chassis/VIN mismatch requires manual inspection.',
          ),
        );
      }
      if (engine != null &&
          matchedVehicle.engineNumber.isNotEmpty &&
          engine != matchedVehicle.engineNumber.toUpperCase()) {
        mismatches.add(
          OcrMismatch(
            field: 'Engine number',
            expected: matchedVehicle.engineNumber,
            found: engine,
            reason: 'Engine number differs from registered vehicle.',
          ),
        );
      }
      if (owner != null &&
          matchedVehicle.ownerName.isNotEmpty &&
          !_namesRoughlyMatch(owner, matchedVehicle.ownerName)) {
        mismatches.add(
          OcrMismatch(
            field: 'Owner name',
            expected: matchedVehicle.ownerName,
            found: owner,
            reason: 'Owner name on document does not match vehicle owner.',
          ),
        );
      }
    }

    // Cross-check KYC ID number against linked party profile if present.
    if (idNumber != null) {
      for (final p in parties) {
        final nameHit =
            linkedUpper.contains(p.fullName.toUpperCase()) ||
            (owner != null && _namesRoughlyMatch(owner, p.fullName));
        if (nameHit && p.idDocNumber.isNotEmpty) {
          final expectedId =
              p.idDocNumber.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
          final foundId =
              idNumber.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
          if (expectedId != foundId) {
            mismatches.add(
              OcrMismatch(
                field: 'Identity document #',
                expected: p.maskedDocNumber,
                found: foundId,
                reason: 'ID number does not match ${p.fullName}\'s KYC record.',
              ),
            );
          }
          break;
        }
      }
    }

    return OcrExtractionResult(
      rawText: normalized,
      extractedPlate: plate,
      extractedRcNumber: rcNumber,
      extractedVin: vin,
      extractedEngineNumber: engine,
      extractedOwnerName: owner,
      extractedIdNumber: idNumber,
      confidence: confidence,
      isUnreadable: isUnreadable,
      unreadableReason: unreadableReason,
      mismatches: mismatches,
      scannedAt: now,
    );
  }

  static bool _namesRoughlyMatch(String a, String b) {
    final na = a.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    final nb = b.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    return na == nb || na.contains(nb) || nb.contains(na);
  }

  static bool _hasValidImageSignature(Uint8List bytes) {
    if (bytes.length < 4) return false;
    // PNG: 89 50 4E 47
    if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
      return true;
    }
    // JPEG: FF D8 FF
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return true;
    }
    // WEBP: RIFF....WEBP
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    return false;
  }

  static String _extractEmbeddedText(Uint8List bytes) {
    final decoded = latin1.decode(bytes, allowInvalid: true);
    final segments = RegExp(r'[A-Za-z0-9:/.,#\- ]{6,}')
        .allMatches(decoded)
        .map((m) => m.group(0)!.trim())
        .where((s) => RegExp(r'[A-Za-z]').hasMatch(s))
        .where((s) => !s.startsWith('/Font') && !s.startsWith('/Type'))
        .toList();
    return segments.join(' ').trim();
  }
}
