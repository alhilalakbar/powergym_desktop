import 'package:flutter/material.dart';

import 'package:powergym_desktop/features/reports/domain/report_period.dart';

typedef ReportPeriodLabelBuilder = String Function(ReportPeriodPreset preset);

class ReportPeriodFilter extends StatelessWidget {
  const ReportPeriodFilter({
    required this.period,
    required this.onChanged,
    this.labelBuilder = _defaultLabel,
    this.width = 180,
    super.key,
  });

  final ReportPeriod period;
  final ValueChanged<ReportPeriod> onChanged;
  final ReportPeriodLabelBuilder labelBuilder;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: DropdownButtonFormField<ReportPeriodPreset>(
      initialValue: period.preset,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Periode'),
      items: ReportPeriodPreset.values
          .map(
            (preset) => DropdownMenuItem(
              value: preset,
              child: Text(labelBuilder(preset)),
            ),
          )
          .toList(),
      onChanged: (preset) => _select(context, preset),
    ),
  );

  Future<void> _select(BuildContext context, ReportPeriodPreset? preset) async {
    if (preset == null) return;
    if (preset != ReportPeriodPreset.custom) {
      onChanged(ReportPeriod.fromPresetBusiness(preset));
      return;
    }

    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(start: period.start, end: period.end),
    );
    if (range == null || !context.mounted) return;
    onChanged(ReportPeriod.custom(range.start, range.end));
  }

  static String _defaultLabel(ReportPeriodPreset preset) => switch (preset) {
    ReportPeriodPreset.today => 'Hari Ini',
    ReportPeriodPreset.last7Days => '7 Hari Terakhir',
    ReportPeriodPreset.thisMonth => 'Bulan Ini',
    ReportPeriodPreset.lastMonth => 'Bulan Lalu',
    ReportPeriodPreset.thisYear => 'Tahun Ini',
    ReportPeriodPreset.custom => 'Custom',
  };
}
