/// Centralized input validation, sanitization, and rate-limiting guards
/// to protect local storage and future REST/GraphQL API endpoints.
abstract final class InputProtection {
  static String sanitizeText(String raw, {int maxLength = 500}) {
    // Strip ASCII control characters (except newlines/tabs) & trim length.
    var clean = raw.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '');
    // Neutralize angle-bracket script/HTML injection vectors.
    clean = clean.replaceAll('<', '').replaceAll('>', '').trim();
    if (clean.length > maxLength) {
      clean = clean.substring(0, maxLength);
    }
    return clean;
  }

  static String sanitizeIdentifier(String raw, {int maxLength = 32}) {
    final clean = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9\-_.]'), '');
    return clean.length > maxLength ? clean.substring(0, maxLength) : clean;
  }

  static bool isValidEmail(String email) {
    return RegExp(r'^[^@\s<>]{1,64}@[^@\s<>]{1,128}\.[A-Za-z]{2,12}$')
        .hasMatch(email.trim());
  }

  static bool isValidPhoneE164(String phone) {
    final clean = phone.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(clean);
  }

  static bool isValidPlate(String plate) {
    final clean = plate.trim().toUpperCase().replaceAll(RegExp(r'[\s\-]'), '');
    return RegExp(r'^[A-Z]{2}\d{1,2}[A-Z]{1,3}\d{3,4}$').hasMatch(clean);
  }

  static bool isValidAmount(double value, {double max = 10000000}) {
    return value.isFinite && value > 0 && value <= max;
  }

  static bool containsSuspiciousPayload(String raw) {
    final lower = raw.toLowerCase();
    return lower.contains('<script') ||
        lower.contains('javascript:') ||
        lower.contains('drop table') ||
        lower.contains('union select') ||
        lower.contains('../');
  }
}

/// Simple sliding-window rate limiter for auth, OTP, and refund actions.
class SlidingWindowRateLimiter {
  SlidingWindowRateLimiter({
    this.maxRequests = 5,
    this.window = const Duration(seconds: 60),
  });

  final int maxRequests;
  final Duration window;
  final Map<String, List<DateTime>> _hits = {};

  bool allow(String key, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final cutoff = current.subtract(window);
    final timestamps = (_hits[key] ?? [])
        .where((t) => t.isAfter(cutoff))
        .toList();
    if (timestamps.length >= maxRequests) {
      _hits[key] = timestamps;
      return false;
    }
    timestamps.add(current);
    _hits[key] = timestamps;
    return true;
  }

  int remaining(String key, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final cutoff = current.subtract(window);
    final used = (_hits[key] ?? []).where((t) => t.isAfter(cutoff)).length;
    final rem = maxRequests - used;
    return rem < 0 ? 0 : rem;
  }
}
