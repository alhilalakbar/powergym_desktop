/// The API's purchasing datetime columns are MariaDB `datetime` values.
///
/// Values with an offset (including `Z`) represent an instant and are
/// converted to WIB. Values without an offset are operational wall-clock
/// values from the purchasing API and are therefore interpreted as WIB, not
/// as UTC. Date-only values are kept as calendar dates and never shifted.
class ParsedDateTime {
  const ParsedDateTime._({
    required this.value,
    required this.isDateOnly,
    required this.isOperationalLocal,
  });

  final DateTime value;
  final bool isDateOnly;
  final bool isOperationalLocal;
}

ParsedDateTime? parseApiDateTime(String? input) {
  final value = input?.trim();
  if (value == null || value.isEmpty) return null;

  final dateOnly = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value);
  if (dateOnly) {
    final parts = value.split('-').map(int.tryParse).toList();
    if (parts.length == 3 && parts.every((part) => part != null)) {
      final date = DateTime.utc(parts[0]!, parts[1]!, parts[2]!);
      if (date.year == parts[0] &&
          date.month == parts[1] &&
          date.day == parts[2]) {
        return ParsedDateTime._(
          value: date,
          isDateOnly: true,
          isOperationalLocal: false,
        );
      }
    }
    return null;
  }

  final hasOffset =
      value.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(value);
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return null;

  if (hasOffset) {
    return ParsedDateTime._(
      value: parsed.toUtc().add(const Duration(hours: 7)),
      isDateOnly: false,
      isOperationalLocal: false,
    );
  }

  // Preserve wall-clock components. UTC is used as a neutral container so
  // the host machine timezone cannot affect formatting.
  return ParsedDateTime._(
    value: DateTime.utc(
      parsed.year,
      parsed.month,
      parsed.day,
      parsed.hour,
      parsed.minute,
      parsed.second,
      parsed.millisecond,
      parsed.microsecond,
    ),
    isDateOnly: false,
    isOperationalLocal: true,
  );
}
