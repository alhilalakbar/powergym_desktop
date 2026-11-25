part of './reports_page.dart';

class VisitReportPage extends ConsumerStatefulWidget {
  const VisitReportPage({super.key});
  @override
  ConsumerState<VisitReportPage> createState() => _VisitReportPageState();
}

class _VisitReportPageState extends ConsumerState<VisitReportPage> {
  late ReportPeriod _period;
  @override
  void initState() {
    super.initState();
    _period = ReportPeriod.todayBusiness();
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
                  onChanged: (period) => setState(() => _period = period),
                  labelBuilder: (preset) => switch (preset) {
                    ReportPeriodPreset.today => 'Hari Ini',
                    ReportPeriodPreset.last7Days => 'Last 7 Days',
                    ReportPeriodPreset.thisMonth => 'This Month',
                    ReportPeriodPreset.lastMonth => 'Last Month',
                    ReportPeriodPreset.thisYear => 'This Year',
                    ReportPeriodPreset.custom => 'Rentang Khusus',
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _ExportButton(
                period: _period,
                format: 'pdf',
                module: 'legacy',
                category: 'visits',
                onComplete: () {},
              ),
              const SizedBox(width: 8),
              _ExportButton(
                period: _period,
                format: 'xlsx',
                module: 'legacy',
                category: 'visits',
                onComplete: () {},
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ReportErrorView(
                error: error,
                showDetails: true,
                onRetry: () => ref.invalidate(reportSummaryProvider(_query)),
              ),
              data: (_) => ListView(
                children: [
                  _VisitTransactionSection(
                    query: _query,
                    initialCategory: 'visit',
                    productOnly: true,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitTransactionSection extends ConsumerStatefulWidget {
  const _VisitTransactionSection({
    required this.query,
    required this.initialCategory,
    this.productOnly = false,
  });
  final ReportQuery query;
  final String initialCategory;
  final bool productOnly;
  @override
  ConsumerState<_VisitTransactionSection> createState() =>
      _VisitTransactionSectionState();
}

class _VisitTransactionSectionState
    extends ConsumerState<_VisitTransactionSection> {
  late String category = 'visit';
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
                    builder: (_) => _VisitTransactionDialog(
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

class _VisitTransactionDialog extends StatelessWidget {
  const _VisitTransactionDialog({
    required this.transaction,
    required this.category,
  });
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
