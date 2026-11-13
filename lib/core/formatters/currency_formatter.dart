String formatRupiahValue(String? value) {
  final input = value?.trim();
  if (input == null || input.isEmpty) return '—';

  final match = RegExp(r'^(-?)(\d+)(?:[.,](\d+))?$').firstMatch(input);
  if (match == null) return '—';

  final negative = match.group(1) == '-';
  var integerPart = match.group(2)!;
  final fractionPart = match.group(3);
  if (fractionPart != null && fractionPart.length > 2) return '—';

  integerPart = integerPart.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  final grouped = integerPart.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );

  final fraction = fractionPart == null
      ? ''
      : fractionPart == '00'
      ? ''
      : ',${fractionPart.padRight(2, '0')}';
  final isZero =
      integerPart == '0' && (fractionPart == null || fractionPart == '00');
  return '${negative && !isZero ? '-' : ''}Rp$grouped$fraction';
}
