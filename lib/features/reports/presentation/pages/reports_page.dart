import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/features/reports/data/models/report_models.dart';
import 'package:powergym_desktop/features/reports/data/repositories/report_repository.dart';
import 'package:powergym_desktop/features/reports/domain/report_period.dart';
import 'package:powergym_desktop/features/reports/presentation/providers/reports_providers.dart';
import 'package:powergym_desktop/features/reports/presentation/widgets/report_period_filter.dart';
import 'package:powergym_desktop/features/reports/presentation/widgets/report_section.dart';
import 'package:powergym_desktop/features/reports/presentation/widgets/report_state_views.dart';

part './revenue_report_page.dart';
part './sales_report_page.dart';
part './non_member_visits_report_page.dart';

@visibleForTesting
const reportSummaryContentKey = ValueKey<String>('report-summary-content');

enum ReportTab { summary, products, transactions, payments, exportHistory }

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({
    this.initialTab = ReportTab.summary,
    this.singleTab = false,
    this.initialTransactionCategory = 'product',
    super.key,
  });
  final ReportTab initialTab;
  final bool singleTab;
  final String initialTransactionCategory;
  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  late ReportPeriod _period;
  late ReportTab _activeTab;
  late String _transactionExportCategory;
  int _productPage = 1;

  @override
  void initState() {
    super.initState();
    _period = ReportPeriod.todayBusiness();
    _activeTab = widget.initialTab;
    _transactionExportCategory = widget.initialTransactionCategory;
  }

  ReportQuery get _query => ReportQuery(
    start: _period.startQuery,
    end: _period.endQuery,
    trendPeriod: _period.trendPeriod,
  );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reportSummaryProvider(_query));
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TransactionToolbar(
            leading: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: state.isLoading
                      ? null
                      : () => ref.invalidate(reportSummaryProvider(_query)),
                  icon: const Icon(Icons.refresh),
                ),
                const SizedBox(width: 8),
                ReportPeriodFilter(
                  period: _period,
                  onChanged: (period) => setState(() {
                    _period = period;
                    _productPage = 1;
                  }),
                  labelBuilder: _periodName,
                ),
              ],
            ),
            search:
                widget.singleTab && widget.initialTab == ReportTab.transactions
                ? null
                : null,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _ExportButton(
                period: _period,
                format: 'pdf',
                module: _exportModule,
                category: _exportCategory,
                onComplete: () =>
                    ref.invalidate(reportExportHistoryProvider(1)),
              ),
              const SizedBox(width: 8),
              _ExportButton(
                period: _period,
                format: 'xlsx',
                module: _exportModule,
                category: _exportCategory,
                onComplete: () =>
                    ref.invalidate(reportExportHistoryProvider(1)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (!widget.singleTab) ...[
            _ReportTabSwitcher(
              activeTab: _activeTab,
              onChanged: (tab) => setState(() => _activeTab = tab),
            ),
            const SizedBox(height: 16),
          ],
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ReportErrorView(
                error: error,
                showDetails: true,
                onRetry: () => ref.invalidate(reportSummaryProvider(_query)),
              ),
              data: (summary) => _ReportContent(
                summary: summary,
                query: _query,
                activeTab: _activeTab,
                initialTransactionCategory: widget.initialTransactionCategory,
                productOnly:
                    widget.singleTab &&
                    widget.initialTab == ReportTab.transactions &&
                    widget.initialTransactionCategory == 'product',
                productPage: _productPage,
                onProductPageChanged: (page) =>
                    setState(() => _productPage = page),
                onTransactionCategoryChanged: (category) => setState(() {
                  _transactionExportCategory = category;
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String get _exportCategory {
    if (widget.initialTab != ReportTab.transactions) return 'all';
    return switch (_transactionExportCategory) {
      'product' => 'sales',
      'membership' => 'membership',
      'visit' => 'visits',
      _ => 'all',
    };
  }

  String get _exportModule {
    if (widget.initialTab != ReportTab.transactions) return 'revenue';
    return switch (_transactionExportCategory) {
      'product' => 'sales',
      'membership' => 'membership',
      'visit' => 'legacy',
      _ => 'legacy',
    };
  }

  String _periodName(ReportPeriodPreset preset) => switch (preset) {
    ReportPeriodPreset.today => 'Hari Ini',
    ReportPeriodPreset.last7Days => 'Last 7 Days',
    ReportPeriodPreset.thisMonth => 'This Month',
    ReportPeriodPreset.lastMonth => 'Last Month',
    ReportPeriodPreset.thisYear => 'This Year',
    ReportPeriodPreset.custom => 'Rentang Khusus',
  };
}

class _ReportTabSwitcher extends StatelessWidget {
  const _ReportTabSwitcher({required this.activeTab, required this.onChanged});
  final ReportTab activeTab;
  final ValueChanged<ReportTab> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<ReportTab>(
    segments: const [
      ButtonSegment(value: ReportTab.summary, label: Text('Ringkasan')),
      ButtonSegment(value: ReportTab.products, label: Text('Produk')),
      ButtonSegment(value: ReportTab.transactions, label: Text('Transaksi')),
      ButtonSegment(value: ReportTab.payments, label: Text('Pembayaran')),
      ButtonSegment(
        value: ReportTab.exportHistory,
        label: Text('Riwayat Ekspor'),
      ),
    ],
    selected: {activeTab},
    onSelectionChanged: (selection) => onChanged(selection.first),
    style: ButtonStyle(
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.background
            : AppColors.textSecondary,
      ),
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.surface,
      ),
    ),
  );
}

class _TransactionSection extends ConsumerStatefulWidget {
  const _TransactionSection({
    required this.query,
    required this.initialCategory,
    required this.onCategoryChanged,
    this.productOnly = false,
  });
  final ReportQuery query;
  final String initialCategory;
  final ValueChanged<String> onCategoryChanged;
  final bool productOnly;
  @override
  ConsumerState<_TransactionSection> createState() =>
      _TransactionSectionState();
}

class _ExportHistorySection extends ConsumerStatefulWidget {
  const _ExportHistorySection();
  @override
  ConsumerState<_ExportHistorySection> createState() =>
      _ExportHistorySectionState();
}

class _ExportHistorySectionState extends ConsumerState<_ExportHistorySection> {
  int page = 1;
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reportExportHistoryProvider(page));
    return ReportSection(
      title: 'Riwayat Ekspor',
      child: state.when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) =>
            Text('Gagal memuat riwayat export: ${describeException(e)}'),
        data: (result) => result.items.isEmpty
            ? const Text('Belum ada riwayat export.')
            : Column(
                children: [
                  AppDataTable<ExportHistoryItem>(
                    items: result.items,
                    columns: [
                      AppTableColumn(
                        label: 'Exported at',
                        width: 190,
                        cell: (i, _) => Text(formatApiDateTime(i.exportedAt)),
                      ),
                      AppTableColumn(
                        label: 'Owner',
                        width: 170,
                        cell: (i, _) => Text(i.owner),
                      ),
                      AppTableColumn(
                        label: 'Format',
                        width: 90,
                        cell: (i, _) => Text(i.format.toUpperCase()),
                      ),
                      AppTableColumn(
                        label: 'Period',
                        width: 190,
                        cell: (i, _) => Text(
                          i.period == null
                              ? 'All data'
                              : '${i.period!.start} – ${i.period!.end}',
                        ),
                      ),
                      AppTableColumn(
                        label: 'Category',
                        width: 100,
                        cell: (i, _) => Text(i.category),
                      ),
                      AppTableColumn(
                        label: 'Modul',
                        width: 120,
                        cell: (i, _) => Text(i.module),
                      ),
                    ],
                  ),
                  AppTablePagination(
                    meta: result.meta,
                    onPrevious: result.meta.currentPage > 1
                        ? () => setState(() => page--)
                        : null,
                    onNext: result.meta.currentPage < result.meta.lastPage
                        ? () => setState(() => page++)
                        : null,
                  ),
                ],
              ),
      ),
    );
  }
}

class _TransactionSectionState extends ConsumerState<_TransactionSection> {
  late String category = widget.productOnly
      ? 'product'
      : widget.initialCategory;
  String status = 'semua';
  String search = '';
  int page = 1;

  @override
  void didUpdateWidget(covariant _TransactionSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query.start != widget.query.start ||
        oldWidget.query.end != widget.query.end) {
      setState(() => page = 1);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onCategoryChanged(category);
    });
  }

  @override
  Widget build(BuildContext context) {
    final query = ReportTransactionQuery(
      category: category,
      status: status,
      search: search,
      start: widget.query.start,
      end: widget.query.end,
      page: page,
    );
    final state = ref.watch(reportTransactionsProvider(query));
    return ReportSection(
      title: 'Transactions',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TransactionToolbar(
            leading: IconButton(
              tooltip: 'Refresh',
              onPressed: state.isLoading
                  ? null
                  : () => ref.invalidate(reportTransactionsProvider(query)),
              icon: const Icon(Icons.refresh),
            ),
            filters: [
              if (!widget.productOnly)
                DropdownButton<String>(
                  value: category,
                  items: const [
                    DropdownMenuItem(value: 'product', child: Text('Product')),
                    DropdownMenuItem(
                      value: 'membership',
                      child: Text('Membership'),
                    ),
                    DropdownMenuItem(value: 'visit', child: Text('Visit')),
                  ],
                  onChanged: (value) => setState(() {
                    category = value!;
                    page = 1;
                    widget.onCategoryChanged(category);
                  }),
                ),
              _labeledDropdown<String>(
                label: 'Status transaksi',
                value: status,
                items: const [
                  DropdownMenuItem(value: 'semua', child: Text('Semua Status')),
                  DropdownMenuItem(value: 'pending', child: Text('Pending')),
                  DropdownMenuItem(value: 'berhasil', child: Text('Berhasil')),
                  DropdownMenuItem(
                    value: 'dibatalkan',
                    child: Text('Dibatalkan'),
                  ),
                ],
                onChanged: (value) => setState(() {
                  status = value!;
                  page = 1;
                }),
              ),
            ],
            search: SizedBox(
              width: 240,
              child: TextField(
                decoration: const InputDecoration(
                  labelText: 'Cari transaksi produk',
                ),
                onSubmitted: (value) => setState(() {
                  search = value.trim();
                  page = 1;
                }),
              ),
            ),
          ),
          const SizedBox(height: 12),
          state.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) =>
                Text('Gagal memuat transaksi: ${describeException(e)}'),
            data: (result) => Column(
              children: [
                AppDataTable<ReportTransaction>(
                  items: result.items,
                  emptyMessage: 'Belum ada transaksi produk.',
                  onRowTap: (item) => showDialog<void>(
                    context: context,
                    builder: (_) => _TransactionDialog(
                      transaction: item,
                      category: category,
                    ),
                  ),
                  columns: [
                    AppTableColumn(
                      label: 'Kode',
                      width: 190,
                      cell: (i, _) => Text(i.code),
                    ),
                    _moneyColumn('Nominal', (i) => i.amount),
                    AppTableColumn(
                      label: 'Metode',
                      width: 130,
                      cell: (i, _) => Text(i.method),
                    ),
                    AppTableColumn(
                      label: 'Status',
                      width: 120,
                      cell: (i, _) => Text(i.status),
                    ),
                    AppTableColumn(
                      label: 'Dibayar pada',
                      width: 190,
                      cell: (i, _) => Text(formatApiDateTime(i.paidAt)),
                    ),
                  ],
                ),
                AppTablePagination(
                  meta: result.meta,
                  onPrevious: result.meta.currentPage > 1
                      ? () => setState(() => page--)
                      : null,
                  onNext: result.meta.currentPage < result.meta.lastPage
                      ? () => setState(() => page++)
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _labeledDropdown<T>({
    required String label,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) => SizedBox(
    width: 180,
    child: DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: items,
      onChanged: onChanged,
    ),
  );
}

class _TransactionDialog extends StatelessWidget {
  const _TransactionDialog({required this.transaction, required this.category});
  final ReportTransaction transaction;
  final String category;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Transaction detail'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ID: ${transaction.id}'),
        Text('Code: ${transaction.code}'),
        Text(
          'Amount: ${transaction.amount == null ? '—' : formatRupiahValue(transaction.amount!.toStringAsFixed(2))}',
        ),
        Text('Method: ${transaction.method}'),
        Text('Status: ${transaction.status}'),
        Text('Paid at: ${formatApiDateTime(transaction.paidAt)}'),
        if (category == 'membership') ...[
          Text('Member code: ${transaction.memberCode ?? '—'}'),
          Text('Member name: ${transaction.memberName ?? '—'}'),
        ],
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Close'),
      ),
    ],
  );
}
