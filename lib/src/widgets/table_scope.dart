import 'package:flutter/widgets.dart';

import '../models/paged_table_strings.dart';
import '../utils/digits.dart';

/// Resolved strings and digit style shared by the parts of a table.
@immutable
class TableLocale {
  /// Creates a table locale.
  const TableLocale(this.strings, this.digitStyle);

  /// Resolves [strings] and [digitStyle], falling back to the ambient locale.
  factory TableLocale.resolve(
    BuildContext context, {
    PagedTableStrings? strings,
    DigitStyle? digitStyle,
  }) {
    final languageCode = Localizations.maybeLocaleOf(context)?.languageCode;
    return TableLocale(
      strings ?? PagedTableStrings.of(context),
      digitStyle ??
          (languageCode == null
              ? DigitStyle.latin
              : DigitStyle.forLanguage(languageCode)),
    );
  }

  /// The texts.
  final PagedTableStrings strings;

  /// The digit glyphs.
  final DigitStyle digitStyle;

  /// [text] with its digits localized.
  String digits(Object text) => localizeDigits(text.toString(), digitStyle);
}
