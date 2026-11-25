enum ReportPeriodPreset {
  today,
  last7Days,
  thisMonth,
  lastMonth,
  thisYear,
  custom,
}

DateTime _businessNow() => DateTime.now().toUtc().add(const Duration(hours: 7));

class ReportPeriod {
  const ReportPeriod({
    required this.preset,
    required this.start,
    required this.end,
    this.trendPeriod = 'custom',
  });
  final ReportPeriodPreset preset;
  final DateTime start, end;
  final String trendPeriod;

  String get startQuery => _date(start);
  String get endQuery => _date(end);

  static String _date(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static ReportPeriod today(DateTime now) {
    final date = DateTime(now.year, now.month, now.day);
    return ReportPeriod(
      preset: ReportPeriodPreset.today,
      start: date,
      end: date,
      trendPeriod: 'daily',
    );
  }

  static ReportPeriod todayBusiness() => today(_businessNow());

  static ReportPeriod fromPreset(ReportPeriodPreset preset, DateTime now) {
    final todayDate = DateTime(now.year, now.month, now.day);
    switch (preset) {
      case ReportPeriodPreset.today:
        return today(todayDate);
      case ReportPeriodPreset.last7Days:
        return ReportPeriod(
          preset: preset,
          start: todayDate.subtract(const Duration(days: 6)),
          end: todayDate,
        );
      case ReportPeriodPreset.thisMonth:
        return ReportPeriod(
          preset: preset,
          start: DateTime(todayDate.year, todayDate.month),
          end: todayDate,
        );
      case ReportPeriodPreset.lastMonth:
        final start = DateTime(todayDate.year, todayDate.month - 1);
        return ReportPeriod(
          preset: preset,
          start: start,
          end: DateTime(todayDate.year, todayDate.month, 0),
        );
      case ReportPeriodPreset.thisYear:
        return ReportPeriod(
          preset: preset,
          start: DateTime(todayDate.year),
          end: DateTime(todayDate.year, 12, 31),
          trendPeriod: 'yearly',
        );
      case ReportPeriodPreset.custom:
        return today(todayDate);
    }
  }

  static ReportPeriod fromPresetBusiness(ReportPeriodPreset preset) =>
      fromPreset(preset, _businessNow());

  static ReportPeriod custom(DateTime start, DateTime end) => ReportPeriod(
    preset: ReportPeriodPreset.custom,
    start: DateTime(start.year, start.month, start.day),
    end: DateTime(end.year, end.month, end.day),
  );
}
