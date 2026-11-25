import 'package:pdf/pdf.dart';

/// Text metrics used to budget receipt pages before the PDF widgets are built.
/// The fonts are the same PDF Type 1 fonts used by the default pw.Text style.
class ReceiptLayoutMetrics {
  ReceiptLayoutMetrics._();

  static final PdfDocument _metricsDocument = PdfDocument();
  static final PdfFont _regular = PdfFont.helvetica(_metricsDocument);
  static final PdfFont _bold = PdfFont.helveticaBold(_metricsDocument);

  static const double regularFontSize = 12;
  static const double titleFontSize = 12;
  static const double headerFontSize = 16;

  static double width(
    String value, {
    double fontSize = regularFontSize,
    bool bold = false,
  }) {
    final font = bold ? _bold : _regular;
    return font.stringMetrics(value).advanceWidth * fontSize;
  }

  static double lineHeight({
    double fontSize = regularFontSize,
    bool bold = false,
  }) {
    final font = bold ? _bold : _regular;
    return font.emptyLineHeight * fontSize;
  }

  static int wrappedLineCount(
    String value,
    double maxWidth, {
    double fontSize = regularFontSize,
    bool bold = false,
  }) {
    final lines = wrap(value, maxWidth, fontSize: fontSize, bold: bold);
    return lines.length;
  }

  static List<String> wrap(
    String value,
    double maxWidth, {
    double fontSize = regularFontSize,
    bool bold = false,
  }) {
    final normalized = value.trim();
    if (normalized.isEmpty) return const [''];
    if (maxWidth <= 0) return [normalized];

    final result = <String>[];
    var current = '';
    for (final word in normalized.split(RegExp(r'\s+'))) {
      if (width(word, fontSize: fontSize, bold: bold) > maxWidth) {
        if (current.isNotEmpty) {
          result.add(current);
          current = '';
        }
        for (var offset = 0; offset < word.length;) {
          var end = offset + 1;
          while (end <= word.length &&
              width(
                    word.substring(offset, end),
                    fontSize: fontSize,
                    bold: bold,
                  ) <=
                  maxWidth) {
            end++;
          }
          final splitEnd = end - 1;
          if (splitEnd <= offset) {
            result.add(word.substring(offset, offset + 1));
            offset++;
          } else {
            result.add(word.substring(offset, splitEnd));
            offset = splitEnd;
          }
        }
        continue;
      }

      final candidate = current.isEmpty ? word : '$current $word';
      if (width(candidate, fontSize: fontSize, bold: bold) > maxWidth &&
          current.isNotEmpty) {
        result.add(current);
        current = word;
      } else {
        current = candidate;
      }
    }
    if (current.isNotEmpty) result.add(current);
    return result.isEmpty ? const [''] : result;
  }
}
