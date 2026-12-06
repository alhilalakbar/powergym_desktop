import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/features/reports/data/models/report_module_models.dart';
import 'package:powergym_desktop/features/reports/domain/report_period.dart';
import 'package:powergym_desktop/features/reports/presentation/providers/reports_providers.dart';
import 'package:powergym_desktop/features/reports/presentation/widgets/report_period_filter.dart';
import 'package:powergym_desktop/features/reports/presentation/widgets/report_state_views.dart';
import 'package:powergym_desktop/shared/selection/selection_dialog.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/rfid_management/data/models/rfid_management_models.dart';
import 'package:powergym_desktop/features/user_management/data/models/user_management_models.dart';
import 'package:powergym_desktop/features/reports/presentation/selection/checkin_selection_sources.dart';

part './membership_report_page.dart';
part './member_checkin_report_page.dart';
part './inventory_report_page.dart';

class _ReportFrame extends StatelessWidget {
  const _ReportFrame({
    required this.title,
    required this.description,
    required this.period,
    required this.onPeriod,
    required this.child,
    required this.module,
    this.onRefresh,
    this.refreshing = false,
    this.exportMemberId,
    this.exportOperatorId,
    this.exportRfidId,
    this.showHeader = true,
  });
  final String title, description;
  final ReportPeriod? period;
  final ValueChanged<ReportPeriod>? onPeriod;
  final Widget child;
  final String module;
  final VoidCallback? onRefresh;
  final bool refreshing;
  final int? exportMemberId, exportOperatorId, exportRfidId;
  final bool showHeader;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
        TransactionToolbar(
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onRefresh != null)
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: refreshing ? null : onRefresh,
                  icon: const Icon(Icons.refresh),
                ),
              if (onRefresh != null && period != null && onPeriod != null)
                const SizedBox(width: 8),
              if (period != null && onPeriod != null)
                SizedBox(
                  width: 180,
                  child: ReportPeriodFilter(
                    period: period!,
                    onChanged: onPeriod!,
                  ),
                ),
            ],
          ),
        ),
        if (period != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Periode: ${formatApiDate(period!.startQuery)} s.d. ${formatApiDate(period!.endQuery)} WIB',
            ),
          ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _ModuleExportButton(
              module: module,
              format: 'pdf',
              start: period?.startQuery,
              end: period?.endQuery,
              memberId: exportMemberId,
              operatorId: exportOperatorId,
              rfidId: exportRfidId,
            ),
            const SizedBox(width: 8),
            _ModuleExportButton(
              module: module,
              format: 'xlsx',
              start: period?.startQuery,
              end: period?.endQuery,
              memberId: exportMemberId,
              operatorId: exportOperatorId,
              rfidId: exportRfidId,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(child: child),
      ],
    ),
  );
}

class _ModuleExportButton extends ConsumerStatefulWidget {
  const _ModuleExportButton({
    required this.module,
    required this.format,
    this.start,
    this.end,
    this.memberId,
    this.operatorId,
    this.rfidId,
  });
  final String module, format;
  final String? start, end;
  final int? memberId, operatorId, rfidId;
  @override
  ConsumerState<_ModuleExportButton> createState() =>
      _ModuleExportButtonState();
}

class _ModuleExportButtonState extends ConsumerState<_ModuleExportButton> {
  bool busy = false;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: busy ? null : _export,
    child: Text(busy ? 'Membuat...' : 'Export ${widget.format.toUpperCase()}'),
  );
  Future<void> _export() async {
    setState(() => busy = true);
    try {
      final binary = await ref
          .read(reportRepositoryProvider)
          .moduleExport(
            module: widget.module,
            format: widget.format,
            start: widget.start,
            end: widget.end,
            memberId: widget.memberId,
            operatorId: widget.operatorId,
            rfidId: widget.rfidId,
          );
      await FilePicker.saveFile(
        fileName: 'laporan-${widget.module}.${widget.format}',
        bytes: binary.bytes,
        mimeType: binary.contentType ?? 'application/octet-stream',
        dialogTitle: 'Simpan laporan',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class _Cards extends StatelessWidget {
  const _Cards({required this.values});
  final Map<String, dynamic> values;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    children: values.entries.map((entry) {
      return SizedBox(
        width: 190,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.key),
                const SizedBox(height: 8),
                Text(
                  '${entry.value ?? 0}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
          ),
        ),
      );
    }).toList(),
  );
}

String _status(Object? value) => switch (value?.toString()) {
  'aktif' => 'Aktif',
  'kedaluwarsa' => 'Kedaluwarsa',
  'pending' => 'Menunggu',
  _ => '—',
};
