import 'package:intl/intl.dart';

/// Parses an Egyptian pound amount into integer piasters.
int? parsePiasters(String input) {
  final normalized = _normalizeDigits(input.trim())
      .replaceAll('٬', '')
      .replaceAll(',', '')
      .replaceAll(' ', '')
      .replaceAll('٫', '.');
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(normalized);
  if (match == null) return null;

  final pounds = int.tryParse(match.group(1)!);
  final piasters = int.tryParse((match.group(2) ?? '').padRight(2, '0'));
  if (pounds == null || piasters == null) return null;
  if (pounds > (0x7fffffffffffffff - piasters) ~/ 100) {
    return null;
  }
  final total = pounds * 100 + piasters;
  return total > 0 ? total : null;
}

/// Formats piasters as EGP without converting through floating point.
String formatPiasters(int piasters, String locale) {
  final pounds = piasters ~/ 100;
  final fraction = (piasters % 100).abs().toString().padLeft(2, '0');
  final formattedPounds = NumberFormat.decimalPattern(locale).format(pounds);
  final decimalSeparator = locale.startsWith('ar') ? '٫' : '.';
  final symbol = locale.startsWith('ar') ? 'ج.م' : 'EGP';
  final localizedFraction = _localizeDigits(fraction, locale);
  return '$symbol $formattedPounds$decimalSeparator$localizedFraction';
}

String _normalizeDigits(String value) {
  final buffer = StringBuffer();
  for (final rune in value.runes) {
    final western = switch (rune) {
      >= 0x0660 && <= 0x0669 => rune - 0x0660,
      >= 0x06f0 && <= 0x06f9 => rune - 0x06f0,
      _ => null,
    };
    buffer.write(western ?? String.fromCharCode(rune));
  }
  return buffer.toString();
}

String _localizeDigits(String value, String locale) {
  if (!locale.startsWith('ar')) return value;
  return String.fromCharCodes(
    value.runes.map(
      (rune) => rune >= 0x30 && rune <= 0x39 ? rune - 0x30 + 0x0660 : rune,
    ),
  );
}
