import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Pure-Dart cryptographic envelope & sensitive-field protection helper.
///
/// Uses Encrypt-then-MAC (HMAC-SHA256 CTR keystream + HMAC-SHA256 auth tag)
/// with per-record random nonces so any tampering fails verification cleanly.
///
/// NOTE: For production native builds, store master keys in Android Keystore /
/// iOS Keychain via `flutter_secure_storage` and upgrade to hardware-backed
/// AES-256-GCM / SQLCipher.
class SecurityEnvelope {
  SecurityEnvelope({required Uint8List masterKey})
      : assert(masterKey.length >= 16, 'Master key must be at least 16 bytes.'),
        _encKey = sha256.convert([...masterKey, 0x01]).bytes,
        _macKey = sha256.convert([...masterKey, 0x02]).bytes;

  factory SecurityEnvelope.fromPassphrase(String passphrase, String salt) {
    var derived = utf8.encode('$salt::$passphrase');
    for (var i = 0; i < 64; i++) {
      derived = sha256.convert(derived).bytes;
    }
    return SecurityEnvelope(masterKey: Uint8List.fromList(derived));
  }

  final List<int> _encKey;
  final List<int> _macKey;
  final Random _rng = Random.secure();

  String encryptString(String plaintext) {
    final nonce = List<int>.generate(16, (_) => _rng.nextInt(256));
    final input = utf8.encode(plaintext);
    final keystream = _deriveStream(nonce, input.length);
    final cipher = List<int>.generate(input.length, (i) => input[i] ^ keystream[i]);

    final mac = Hmac(sha256, _macKey).convert([...nonce, ...cipher]).bytes;
    return 'v1:${base64UrlEncode(nonce)}:${base64UrlEncode(cipher)}:${base64UrlEncode(mac)}';
  }

  String decryptString(String envelope) {
    final parts = envelope.split(':');
    if (parts.length != 4 || parts[0] != 'v1') {
      throw const FormatException('Invalid encrypted envelope format.');
    }
    final nonce = base64Url.decode(parts[1]);
    final cipher = base64Url.decode(parts[2]);
    final expectedMac = base64Url.decode(parts[3]);

    final actualMac = Hmac(sha256, _macKey).convert([...nonce, ...cipher]).bytes;
    if (!_constantTimeEquals(actualMac, expectedMac)) {
      throw StateError('Encrypted payload integrity check failed (tampered).');
    }

    final keystream = _deriveStream(nonce, cipher.length);
    final plain = List<int>.generate(cipher.length, (i) => cipher[i] ^ keystream[i]);
    return utf8.decode(plain);
  }

  List<int> _deriveStream(List<int> nonce, int length) {
    final out = <int>[];
    var counter = 0;
    final hmac = Hmac(sha256, _encKey);
    while (out.length < length) {
      final block = hmac.convert([
        ...nonce,
        (counter >> 24) & 0xFF,
        (counter >> 16) & 0xFF,
        (counter >> 8) & 0xFF,
        counter & 0xFF,
      ]).bytes;
      out.addAll(block);
      counter++;
    }
    return out.sublist(0, length);
  }

  bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static String maskPhone(String phone) {
    final clean = phone.trim();
    if (clean.length <= 4) return '••••';
    return '${clean.substring(0, 3)}••••${clean.substring(clean.length - 3)}';
  }

  static String maskEmail(String email) {
    final parts = email.split('@');
    if (parts.length != 2 || parts[0].length < 2) return '•••@•••';
    return '${parts[0].substring(0, 2)}•••@${parts[1]}';
  }
}
