import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/exceptions/app_exception.dart';
import '../../../core/formatters/currency_formatter.dart';
import '../../../core/formatters/date_time_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/feedback_dialog.dart';
import '../data/report_models.dart';
import '../data/report_repository.dart';
import '../domain/report_period.dart';
import 'reports_providers.dart';

@visibleForTesting
const reportSummaryContentKey = ValueKey<String>('report-summary-content');

enum ReportTab { summary, products, transactions, payments, exportHistory }

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({
    this.initialTab = ReportTab.summary,
    this.singleTab = false,
    super.key,
  });
  final ReportTab initialTab;
  final bool singleTab;
  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  late ReportPeriod _period;
  late ReportTab _activeTab;
  int _productPage = 1;

  @override
  void initState() {
    super.initState();
    _period = ReportPeriod.today(DateTime.now());
    _activeTab = widget.initialTab;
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
          Row(
            children: [
              const Spacer(),
              _periodFilter(context),
              const SizedBox(width: 12),
              _ExportButton(
                period: _period,
                format: 'pdf',
                module: widget.initialTab == ReportTab.transactions
                    ? 'sales'
                    : 'revenue',
                onComplete: () =>
                    ref.invalidate(reportExportHistoryProvider(1)),
              ),
              _ExportButton(
                period: _period,
                format: 'xlsx',
                module: widget.initialTab == ReportTab.transactions
                    ? 'sales'
                    : 'revenue',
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
              error: (error, _) => _ErrorContent(
                error: error,
                retry: () => ref.invalidate(reportSummaryProvider(_query)),
              ),
              data: (summary) => _ReportContent(
                summary: summary,
                query: _query,
                activeTab: _activeTab,
                productPage: _productPage,
                onProductPageChanged: (page) =>
                    setState(() => _productPage = page),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _periodFilter(BuildContext context) => Wrap(
    spacing: 10,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      DropdownButton<ReportPeriodPreset>(
        value: _period.preset,
        items: const [
          DropdownMenuItem(
            value: ReportPeriodPreset.today,
            child: Text('Today'),
          ),
          DropdownMenuItem(
            value: ReportPeriodPreset.last7Days,
            child: Text('Last 7 Days'),
          ),
          DropdownMenuItem(
            value: ReportPeriodPreset.thisMonth,
            child: Text('This Month'),
          ),
          DropdownMenuItem(
            value: ReportPeriodPreset.lastMonth,
            child: Text('Last Month'),
          ),
          DropdownMenuItem(
            value: ReportPeriodPreset.thisYear,
            child: Text('This Year'),
          ),
          DropdownMenuItem(
            value: ReportPeriodPreset.custom,
            child: Text('Custom Range'),
          ),
        ],
        onChanged: (preset) async {
          if (preset == null) return;
          if (preset == ReportPeriodPreset.custom) {
            final range = await showDateRangePicker(
              context: context,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
              initialDateRange: DateTimeRange(
                start: _period.start,
                end: _period.end,
              ),
            );
            if (range == null || !mounted) return;
            setState(() {
              _period = ReportPeriod.custom(range.start, range.end);
              _productPage = 1;
            });
          } else {
            setState(() {
              _period = ReportPeriod.fromPreset(preset, DateTime.now());
              _productPage = 1;
            });
          }
        },
      ),
      Text(
        '${formatApiDate(_period.startQuery)} – ${formatApiDate(_period.endQuery)}',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ],
  );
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

class _SummaryContent extends StatelessWidget {
  const _SummaryContent({required this.summary});
  final ReportSummary summary;
  @override
  Widget build(BuildContext context) => Column(
    key: reportSummaryContentKey,
    children: [
      if (!summary.hppComplete)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: .12),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: .5),
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'HPP belum lengkap. Total HPP dan profit ditampilkan sebagai tidak tersedia.',
            ),
          ),
        ),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _MetricCard(label: 'Total Revenue', value: summary.totalRevenue),
          _MetricCard(label: 'Product Revenue', value: summary.productRevenue),
          _MetricCard(
            label: 'Membership Revenue',
            value: summary.membershipRevenue,
          ),
          _MetricCard(label: 'Visit Revenue', value: summary.visitRevenue),
          _MetricCard(label: 'Total HPP', value: summary.totalHpp),
          _MetricCard(label: 'Product Profit', value: summary.productProfit),
        ],
      ),
      const SizedBox(height: 24),
      Text('Volume', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      Text(
        'Member dengan pembayaran: ${summary.membersWithPayment}  •  Non-member visits: ${summary.nonMemberVisits}  •  Unit produk terjual: ${summary.productUnitsSold}',
      ),
    ],
  );
}

class _ExportButton extends ConsumerWidget {
  const _ExportButton({
    required this.period,
    required this.format,
    required this.module,
    required this.onComplete,
  });
  final ReportPeriod period;
  final String format;
  final String module;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context, WidgetRef ref) => OutlinedButton(
    onPressed: () => _export(context, ref),
    child: Text('Export ${format.toUpperCase()}'),
  );

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    try {
      final response = await ref
          .read(reportRepositoryProvider)
          .export(
            format: format,
            module: module,
            start: period.startQuery,
            end: period.endQuery,
          );
      if (response.bytes.isEmpty) throw StateError('File export kosong.');
      final filename =
          _filename(response.contentDisposition) ?? 'laporan-power-gym.$format';
      final saved = await FilePicker.saveFile(
        fileName: filename,
        bytes: response.bytes,
        mimeType: response.contentType ?? 'application/octet-stream',
        dialogTitle: 'Simpan laporan ${format.toUpperCase()}',
      );
      onComplete();
      if (!context.mounted) return;
      if (saved == null) {
        await AppFeedback.showInformation(
          context,
          title: 'Export Berhasil Dibuat',
          message: 'Export server berhasil dibuat, tetapi file lokal tidak disimpan.',
        );
      } else {
        await AppFeedback.showSuccess(
          context,
          title: 'Laporan Tersimpan',
          message: 'Laporan berhasil disimpan.',
        );
      }
    } catch (error) {
      if (!context.mounted) return;
      await AppFeedback.showException(
        context,
        title: 'Export Gagal',
        error: error,
      );
    }
  }

  String? _filename(String? disposition) {
    if (disposition == null) return null;
    final match = RegExp(r'filename="?([^";]+)').firstMatch(disposition);
    return match?.group(1);
  }
}

class _ReportContent extends ConsumerWidget {
  const _ReportContent({
    required this.summary,
    required this.query,
    required this.activeTab,
    required this.productPage,
    required this.onProductPageChanged,
  });
  final ReportSummary summary;
  final ReportQuery query;
  final ReportTab activeTab;
  final int productPage;
  final ValueChanged<int> onProductPageChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      children: [
        switch (activeTab) {
          ReportTab.summary => _SummaryTab(query: query, summary: summary),
          ReportTab.products => _ProductTab(
            query: query,
            page: productPage,
            onPageChanged: onProductPageChanged,
          ),
          ReportTab.transactions => _TransactionSection(query: query),
          ReportTab.payments => _PaymentMethodsTab(query: query),
          ReportTab.exportHistory => const _ExportHistorySection(),
        },
      ],
    );
  }
}

class _SummaryTab extends ConsumerWidget {
  const _SummaryTab({required this.summary, required this.query});
  final ReportSummary summary;
  final ReportQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trends = ref.watch(reportTrendsProvider(query));
    final comparison = ref.watch(reportComparisonProvider(query));
    return Column(
      children: [
        _SummaryContent(summary: summary),
        const SizedBox(height: 28),
        _Section(
          title: 'Revenue Trends',
          child: trends.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) =>
                Text('Gagal memuat trends: ${describeException(e)}'),
            data: (items) => items.isEmpty
                ? const Text('Belum ada data trend.')
                : AppDataTable<RevenueTrendItem>(
                    items: items,
                    columns: [
                      AppTableColumn(
                        label: 'Periode',
                        width: 160,
                        cell: (i, _) => Text(i.period),
                      ),
                      _moneyColumn('Produk', (i) => i.productRevenue),
                      _moneyColumn('Membership', (i) => i.membershipRevenue),
                      _moneyColumn('Visit', (i) => i.visitRevenue),
                      _moneyColumn('Total', (i) => i.totalRevenue),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 24),
        _Section(
          title: 'Comparison',
          child: comparison.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) =>
                Text('Gagal memuat comparison: ${describeException(e)}'),
            data: (item) => AppDataTable<RevenueComparison>(
              items: [item],
              columns: [
                AppTableColumn(
                  label: 'Periode',
                  width: 140,
                  cell: (i, _) => Text(i.period),
                ),
                _moneyColumn('Current', (i) => i.current),
                _moneyColumn('Previous', (i) => i.previous),
                _moneyColumn('Difference', (i) => i.difference),
                AppTableColumn(
                  label: 'Change',
                  width: 130,
                  cell: (i, _) => Text(
                    i.percentageChange == null ? '—' : '${i.percentageChange}%',
                  ),
                ),
                AppTableColumn(
                  label: 'Direction',
                  width: 120,
                  cell: (i, _) => Text(i.direction),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProductTab extends ConsumerWidget {
  const _ProductTab({
    required this.query,
    required this.page,
    required this.onPageChanged,
  });
  final ReportQuery query;
  final int page;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(
      reportProductsProvider(
        ProductReportQuery(start: query.start, end: query.end, page: page),
      ),
    );
    return _Section(
      title: 'Product Analysis',
      child: state.when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) => Text('Gagal memuat produk: ${describeException(e)}'),
        data: (result) => result.items.isEmpty
            ? const Text('Belum ada data produk.')
            : Column(
                children: [
                  AppDataTable<ProductAnalysisItem>(
                    items: result.items,
                    columns: [
                      AppTableColumn(
                        label: 'Produk',
                        width: 220,
                        cell: (i, _) => Text(i.name),
                      ),
                      AppTableColumn(
                        label: 'Kode',
                        width: 140,
                        cell: (i, _) => Text(i.code),
                      ),
                      AppTableColumn(
                        label: 'Unit',
                        width: 90,
                        numeric: true,
                        cell: (i, _) => Text('${i.unitsSold}'),
                      ),
                      _moneyColumn('Revenue', (i) => i.revenue),
                      _moneyColumn('HPP', (i) => i.hpp),
                      _moneyColumn('Profit', (i) => i.profit),
                    ],
                  ),
                  AppTablePagination(
                    meta: result.meta,
                    onPrevious: result.meta.currentPage > 1
                        ? () => onPageChanged(page - 1)
                        : null,
                    onNext: result.meta.currentPage < result.meta.lastPage
                        ? () => onPageChanged(page + 1)
                        : null,
                  ),
                ],
              ),
      ),
    );
  }
}

class _PaymentMethodsTab extends ConsumerWidget {
  const _PaymentMethodsTab({required this.query});
  final ReportQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reportPaymentMethodsProvider(query));
    return _Section(
      title: 'Payment Methods',
      child: state.when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) =>
            Text('Gagal memuat metode pembayaran: ${describeException(e)}'),
        data: (map) => Column(
          children: ['product', 'membership', 'visit']
              .map(
                (category) => _PaymentTable(
                  category: category,
                  items: map[category] ?? const [],
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

AppTableColumn<T> _moneyColumn<T>(String label, double? Function(T) value) =>
    AppTableColumn<T>(
      label: label,
      width: 140,
      numeric: true,
      cell: (item, _) => Text(
        value(item) == null
            ? 'Tidak tersedia'
            : formatRupiahValue(value(item)!.toStringAsFixed(2)),
        textAlign: TextAlign.right,
      ),
    );

class _PaymentTable extends StatelessWidget {
  const _PaymentTable({required this.category, required this.items});
  final String category;
  final List<PaymentMethodItem> items;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          category == 'product'
              ? 'Produk'
              : category == 'membership'
              ? 'Membership'
              : 'Visit',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        items.isEmpty
            ? const Text('Belum ada data.')
            : AppDataTable<PaymentMethodItem>(
                items: items,
                columns: [
                  AppTableColumn(
                    label: 'Metode',
                    width: 180,
                    cell: (i, _) => Text(i.method),
                  ),
                  AppTableColumn(
                    label: 'Transaksi Berhasil',
                    width: 160,
                    numeric: true,
                    cell: (i, _) => Text('${i.successfulTransactions}'),
                  ),
                  _moneyColumn('Nominal', (i) => i.amount),
                  AppTableColumn(
                    label: 'Persentase',
                    width: 120,
                    numeric: true,
                    cell: (i, _) =>
                        Text(i.percentage == null ? '—' : '${i.percentage}%'),
                  ),
                ],
              ),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      child,
    ],
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});
  final String label;
  final double? value;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 190,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(
              value == null
                  ? 'Tidak tersedia'
                  : formatRupiahValue(value!.toStringAsFixed(2)),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TransactionSection extends ConsumerStatefulWidget {
  const _TransactionSection({required this.query});
  final ReportQuery query;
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
    return _Section(
      title: 'Export History',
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
  String category = 'product';
  String status = 'semua';
  String search = '';
  int page = 1;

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
    return _Section(
      title: 'Transactions',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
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
                }),
              ),
              DropdownButton<String>(
                value: status,
                items: const [
                  DropdownMenuItem(value: 'semua', child: Text('All statuses')),
                  DropdownMenuItem(value: 'pending', child: Text('Pending')),
                  DropdownMenuItem(
                    value: 'berhasil',
                    child: Text('Successful'),
                  ),
                  DropdownMenuItem(
                    value: 'dibatalkan',
                    child: Text('Cancelled'),
                  ),
                ],
                onChanged: (value) => setState(() {
                  status = value!;
                  page = 1;
                }),
              ),
              SizedBox(
                width: 240,
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search code/member',
                  ),
                  onSubmitted: (value) => setState(() {
                    search = value.trim();
                    page = 1;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          state.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) =>
                Text('Gagal memuat transaksi: ${describeException(e)}'),
            data: (result) => result.items.isEmpty
                ? const Text('Belum ada transaksi.')
                : Column(
                    children: [
                      AppDataTable<ReportTransaction>(
                        items: result.items,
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

class _ErrorContent extends StatelessWidget {
  const _ErrorContent({required this.error, required this.retry});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Gagal memuat laporan: ${describeException(error)}'),
        const SizedBox(height: 12),
        FilledButton(onPressed: retry, child: const Text('Coba lagi')),
      ],
    ),
  );
}
