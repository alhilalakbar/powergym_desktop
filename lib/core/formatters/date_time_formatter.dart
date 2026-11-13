import 'date_time_parser.dart';

const _months = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatApiDate(String? value) {
  final parsed = parseApiDateTime(value);
  if (parsed == null) return '—';
  final date = parsed.value;
  return '${_twoDigits(date.day)} ${_months[date.month - 1]} ${date.year}';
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
  return '${_twoDigits(date.day)} ${_months[date.month - 1]} ${date.year} '
      '• ${_twoDigits(date.hour)}:${_twoDigits(date.minute)} WIB';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
