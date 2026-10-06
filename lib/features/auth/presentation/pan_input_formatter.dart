import 'package:flutter/services.dart';

/// Indian PAN format: 5 letters + 4 digits + 1 letter (e.g. ABCDE1234F).
///
/// Enforces character class per position while typing and uppercases letters.
/// Display stays compact (`ABCDE1234F`) so copy/paste and validation stay simple.
class PanInputFormatter extends TextInputFormatter {
  const PanInputFormatter();
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final buf = StringBuffer();
    for (var i = 0; i < raw.length && buf.length < 10; i++) {
      final ch = raw[i];
      final pos = buf.length;
      if (pos < 5) {
        if (RegExp(r'[A-Z]').hasMatch(ch)) buf.write(ch);
      } else if (pos < 9) {
        if (RegExp(r'[0-9]').hasMatch(ch)) buf.write(ch);
      } else {
        if (RegExp(r'[A-Z]').hasMatch(ch)) buf.write(ch);
      }
    }
    final text = buf.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Soft display hint under the field: `ABCDE 1234 F` once enough chars typed.
String formatPanHint(String pan) {
  final s = pan.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  if (s.isEmpty) return 'Format: ABCDE 1234 F';
  final a = s.substring(0, s.length.clamp(0, 5));
  final b = s.length > 5 ? s.substring(5, s.length.clamp(5, 9)) : '';
  final c = s.length > 9 ? s.substring(9, s.length.clamp(9, 10)) : '';
  return [a, b, c].where((p) => p.isNotEmpty).join(' ');
}

bool isValidPan(String pan) =>
    RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(
      pan.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), ''),
    );
