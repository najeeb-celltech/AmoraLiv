import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'kyc_repository.dart';

/// Free on-device OCR (Google ML Kit) for Aadhaar / PAN fronts.
/// No API key — runs on the phone.
class KycOcrLocal {
  KycOcrLocal._();

  static final TextRecognizer _recognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  static Future<String> _readRaw(String imagePath) async {
    final input = InputImage.fromFilePath(imagePath);
    final result = await _recognizer.processImage(input);
    return result.text;
  }

  /// Aadhaar front → 12-digit number + printed name.
  static Future<KycExtractResult> extractAadhaarFront(String imagePath) async {
    try {
      final raw = await _readRaw(imagePath);
      final aadhaar = _findAadhaar(raw);
      final name = _findAadhaarName(raw, aadhaar);
      return KycExtractResult(
        aadhaarNumber: aadhaar,
        fullName: name,
        warning: aadhaar.isEmpty && name.isEmpty
            ? 'Could not read Aadhaar automatically — enter details manually.'
            : null,
      );
    } catch (_) {
      return const KycExtractResult(
        warning: 'On-device OCR unavailable — try again or enter manually.',
      );
    }
  }

  /// PAN front → PAN (AAAAA9999A) + optional name.
  static Future<KycExtractResult> extractPanFront(String imagePath) async {
    try {
      final raw = await _readRaw(imagePath);
      final pan = _findPan(raw);
      final name = _findPanName(raw, pan);
      return KycExtractResult(
        panNumber: pan,
        fullName: name,
        warning: pan.isEmpty
            ? 'Could not read PAN automatically — enter it manually.'
            : null,
      );
    } catch (_) {
      return const KycExtractResult(
        warning: 'On-device OCR unavailable — try again or enter manually.',
      );
    }
  }

  /// PAN / Aadhaar back → address lines (best-effort).
  static Future<KycExtractResult> extractAddress(String imagePath) async {
    try {
      final raw = await _readRaw(imagePath);
      final address = _findAddress(raw);
      return KycExtractResult(currentAddress: address);
    } catch (_) {
      return const KycExtractResult();
    }
  }

  static String _findAadhaar(String raw) {
    // Prefer spaced 4-4-4 groups, then any 12 consecutive digits.
    final spaced = RegExp(r'\b(\d{4})\s*[-\s]?\s*(\d{4})\s*[-\s]?\s*(\d{4})\b')
        .allMatches(raw);
    for (final m in spaced) {
      final n = '${m.group(1)}${m.group(2)}${m.group(3)}';
      if (_looksLikeAadhaar(n)) return n;
    }
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    for (var i = 0; i <= digits.length - 12; i++) {
      final n = digits.substring(i, i + 12);
      if (_looksLikeAadhaar(n)) return n;
    }
    return '';
  }

  static bool _looksLikeAadhaar(String n) {
    if (!RegExp(r'^\d{12}$').hasMatch(n)) return false;
    // Reject obvious junk (all same digit / sequential placeholders).
    if (RegExp(r'^(\d)\1{11}$').hasMatch(n)) return false;
    return true;
  }

  static String _findPan(String raw) {
    final upper = raw.toUpperCase();
    final m = RegExp(r'\b([A-Z]{5}[0-9]{4}[A-Z])\b').firstMatch(upper);
    if (m != null) return m.group(1)!;
    // OCR sometimes drops spaces mid-token.
    final compact = upper.replaceAll(RegExp(r'[^A-Z0-9]'), ' ');
    final m2 = RegExp(r'\b([A-Z]{5}[0-9]{4}[A-Z])\b').firstMatch(compact);
    return m2?.group(1) ?? '';
  }

  static final _noise = RegExp(
    r'government|india|unique|identification|authority|aadhaar|aadhar|'
    r'dob|year of birth|male|female|vid|enrollment|enrolment|permanent|'
    r'account|number|income|tax|department|signature|father|mother|'
    r'address|download|www\.|uidai|gov\.in|pan|help@|mee seva',
    caseSensitive: false,
  );

  static String _findAadhaarName(String raw, String aadhaar) {
    final lines = raw
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    // Prefer a Latin name line near the Aadhaar digits.
    String? nearNumber;
    for (var i = 0; i < lines.length; i++) {
      final digits = lines[i].replaceAll(RegExp(r'\D'), '');
      if (aadhaar.isNotEmpty && digits.contains(aadhaar)) {
        for (var j = i - 1; j >= 0 && j >= i - 3; j--) {
          final candidate = _cleanName(lines[j]);
          if (candidate.isNotEmpty) {
            nearNumber = candidate;
            break;
          }
        }
        break;
      }
    }
    if (nearNumber != null) return nearNumber;

    for (final line in lines) {
      final candidate = _cleanName(line);
      if (candidate.isNotEmpty) return candidate;
    }
    return '';
  }

  static String _findPanName(String raw, String pan) {
    final lines = raw
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    for (var i = 0; i < lines.length; i++) {
      if (pan.isNotEmpty &&
          lines[i].toUpperCase().replaceAll(' ', '').contains(pan)) {
        for (var j = i - 1; j >= 0 && j >= i - 4; j--) {
          final candidate = _cleanName(lines[j]);
          if (candidate.isNotEmpty) return candidate;
        }
      }
    }
    for (final line in lines) {
      final candidate = _cleanName(line);
      if (candidate.isNotEmpty) return candidate;
    }
    return '';
  }

  static String _cleanName(String line) {
    if (_noise.hasMatch(line)) return '';
    if (RegExp(r'\d{4}').hasMatch(line)) return '';
    // Keep letters, spaces, dots, apostrophes.
    final cleaned = line
        .replaceAll(RegExp(r'[^A-Za-z.\s\-]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.length < 3 || cleaned.length > 60) return '';
    final words = cleaned.split(' ').where((w) => w.length >= 2).toList();
    if (words.length < 2) return '';
    // Likely a person name: mostly Title Case / caps words.
    return words.map((w) {
      if (w.length <= 2) return w.toUpperCase();
      return '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}';
    }).join(' ');
  }

  static String _findAddress(String raw) {
    final lines = raw
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.length > 2)
        .map(_stripAddressLabel)
        .where((l) => l.isNotEmpty)
        .where((l) => !_noise.hasMatch(l))
        .toList();
    // Drop pure ID lines.
    final useful = lines.where((l) {
      final u = l.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
      if (RegExp(r'^\d{12}$').hasMatch(u)) return false;
      if (RegExp(r'^[A-Z]{5}\d{4}[A-Z]$').hasMatch(u)) return false;
      if (RegExp(r'^(ADDRESS|INDIA)$').hasMatch(u)) return false;
      return true;
    }).toList();
    if (useful.isEmpty) return '';
    return formatAddress(useful.take(6).join(', '));
  }

  static String _stripAddressLabel(String line) {
    return line
        .replaceFirst(
          RegExp(r'^(address|addr\.?|s\/o|c\/o|d\/o|w\/o)\s*[:.\-]?\s*',
              caseSensitive: false),
          '',
        )
        .trim();
  }

  /// Clean OCR/Gemini address junk into one readable postal line.
  static String formatAddress(String raw) {
    var s = raw
        .replaceAll(RegExp(r'[\r\n\t]+'), ', ')
        .replaceAll(
          RegExp(
            r'\b(address|addr\.?|unique identification authority of india|uidai|govt?\.?\s*of\s*india|aadhaar|aadhar|download|www\.|help@|meeseva|mee seva)\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'[|/;]+'), ', ')
        .replaceAll(RegExp(r'\s*,\s*'), ', ')
        .replaceAll(RegExp(r',+'), ', ')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .replaceAll(RegExp(r'^[,\s.\-]+|[,\s.\-]+$'), '')
        .trim();
    if (s.isEmpty) return '';

    final parts = s
        .split(', ')
        .map((part) {
          final words = part.split(' ').where((w) => w.isNotEmpty).map((w) {
            if (RegExp(r'^\d{6}$').hasMatch(w)) return w;
            if (RegExp(r'^\d+[A-Za-z]?$').hasMatch(w)) return w;
            if (w.length <= 2) return w.toUpperCase();
            if (w == w.toUpperCase() && RegExp(r'[A-Z]').hasMatch(w)) {
              return '${w[0]}${w.substring(1).toLowerCase()}';
            }
            return w;
          }).toList();
          return words.join(' ');
        })
        .where((p) => p.isNotEmpty && !RegExp(r'^(address|india)$', caseSensitive: false).hasMatch(p))
        .toList();

    s = parts.join(', ');
    s = s
        .replaceAllMapped(
          RegExp(r',\s*(\d{6})\s*,?'),
          (m) => ', ${m.group(1)}',
        )
        .replaceAll(RegExp(r',+'), ', ')
        .replaceAll(RegExp(r'^[,\s]+|[,\s]+$'), '')
        .trim();
    return s.sliceSoft(500);
  }
}

extension on String {
  String sliceSoft(int max) => length <= max ? this : substring(0, max);
}
