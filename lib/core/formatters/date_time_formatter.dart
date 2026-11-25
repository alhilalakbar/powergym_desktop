import 'package:powergym_desktop/core/formatters/date_time_parser.dart';

String formatApiDate(String? value) {
  final parsed = parseApiDateTime(value);
  if (parsed == null) return '—';
  final date = parsed.value;
  return '${_twoDigits(date.day)}-${_twoDigits(date.month)}-${date.year}';
}

String formatApiTime(String? value) {
  final parsed = parseApiDateTime(value);
  if (parsed == null || parsed.isDateOnly) return '—';
  final date = parsed.value;
  return '${_twoDigits(date.hour)}:${_twoDigits(date.minute)} WIB';
}

String formatApiDateTime(String? value) {
  final parsed = parseApiDateTime(value);
  if (parsed == null || parsed.isDateOnly) return '—';
  final date = parsed.value;
  return '${_twoDigits(date.day)}-${_twoDigits(date.month)}-${date.year} '
      '- ${_twoDigits(date.hour)}:${_twoDigits(date.minute)} WIB';
}

/// Formats an API date range without changing the API's ISO values.
String formatApiDateRange(String? start, String? end) {
  final formattedStart = formatApiDate(start);
  final formattedEnd = formatApiDate(end);
  if (formattedStart == '—' || formattedEnd == '—') return '—';
  if (formattedStart == formattedEnd) return formattedStart;
  return '$formattedStart - $formattedEnd';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
