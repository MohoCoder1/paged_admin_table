/// Which digit glyphs the table uses for numbers it renders itself
/// (page numbers, counts).
enum DigitStyle {
  /// 0123456789
  latin,

  /// ۰۱۲۳۴۵۶۷۸۹ (Persian / Urdu)
  persian,

  /// ٠١٢٣٤٥٦٧٨٩ (Arabic-Indic)
  arabic;

  /// The style usually expected for a language code such as `fa` or `ar`.
  static DigitStyle forLanguage(String languageCode) => switch (languageCode) {
        'fa' || 'ur' || 'ps' => DigitStyle.persian,
        'ar' => DigitStyle.arabic,
        _ => DigitStyle.latin,
      };
}

const _latin = '0123456789';
const _persian = '۰۱۲۳۴۵۶۷۸۹';
const _arabic = '٠١٢٣٤٥٦٧٨٩';

String _glyphs(DigitStyle style) => switch (style) {
      DigitStyle.latin => _latin,
      DigitStyle.persian => _persian,
      DigitStyle.arabic => _arabic,
    };

/// Rewrites every digit in [input] (Latin, Persian or Arabic-Indic) using
/// [style].
///
/// ```dart
/// localizeDigits('Page 12', DigitStyle.persian); // 'Page ۱۲'
/// ```
String localizeDigits(String input, DigitStyle style) {
  final target = _glyphs(style);
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    var index = _latin.indexOf(char);
    if (index == -1) index = _persian.indexOf(char);
    if (index == -1) index = _arabic.indexOf(char);
    buffer.write(index == -1 ? char : target[index]);
  }
  return buffer.toString();
}

/// Converts Persian and Arabic-Indic digits in [input] to Latin, for
/// sending user-typed search text to a backend.
String normalizeDigits(String input) => localizeDigits(input, DigitStyle.latin);
