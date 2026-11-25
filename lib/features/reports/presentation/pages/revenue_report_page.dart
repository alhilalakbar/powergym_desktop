part of './reports_page.dart';

enum _RevenueViewMode { summary, charts }

class RevenueReportPage extends ConsumerStatefulWidget {
  const RevenueReportPage({super.key});

  @override
  ConsumerState<RevenueReportPage> createState() => _RevenueReportPageState();
}

class _RevenueReportPageState extends ConsumerState<RevenueReportPage> {
  late ReportPeriod _period;
  int _productPage = 1;
  _RevenueViewMode _viewMode = _RevenueViewMode.summary;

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
    final summaryState = ref.watch(reportSummaryProvider(_query));
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RevenueToolbar(
            period: _period,
            viewMode: _viewMode,
            onViewModeChanged: (mode) => setState(() => _viewMode = mode),
            onPeriodChanged: (period) => setState(() {
              _period = period;
              _productPage = 1;
            }),
            onExportComplete: () =>
                ref.invalidate(reportExportHistoryProvider(1)),
            onRefresh: () => ref.invalidate(reportSummaryProvider(_query)),
            refreshing: summaryState.isLoading,
          ),
          const SizedBox(height: 20),
          Expanded(
            child: summaryState.when(
              loading: ReportLoadingView.new,
              error: (error, _) => ReportErrorView(
                error: error,
                showDetails: true,
                onRetry: () => ref.invalidate(reportSummaryProvider(_query)),
              ),
              data: (summary) => Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: _viewMode == _RevenueViewMode.summary
                      ? ListView(
                          children: [
                            ReportSection(
                              title: 'Ringkasan Pendapatan',
                              child: _RevenueSummarySection(summary: summary),
                            ),
                            const SizedBox(height: 28),
                            _RevenueTrendSection(query: _query),
                            const SizedBox(height: 28),
                            _RevenueComparisonSection(query: _query),
                            const SizedBox(height: 28),
                            _RevenueProfitabilitySection(summary: summary),
                            const SizedBox(height: 28),
                            _PaymentMethodsTab(query: _query),
                            const SizedBox(height: 28),
                            _ProductTab(
                              query: _query,
                              page: _productPage,
                              onPageChanged: (page) =>
                                  setState(() => _productPage = page),
                            ),
                            const SizedBox(height: 28),
                            _RevenueVolumeSection(summary: summary),
                          ],
                        )
                      : _RevenueChartsBody(summary: summary, query: _query),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RevenueSummarySection extends StatelessWidget {
  const _RevenueSummarySection({required this.summary});
  final ReportSummary summary;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _FeaturedRevenueCard(value: summary.totalRevenue),
      const SizedBox(height: 16),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _MetricCard(
            label: 'Pendapatan Produk',
            value: summary.productRevenue,
          ),
          _MetricCard(
            label: 'Pendapatan Membership',
            value: summary.membershipRevenue,
          ),
          _MetricCard(
            label: 'Pendapatan Kunjungan',
            value: summary.visitRevenue,
          ),
        ],
      ),
    ],
  );
}

class _RevenueToolbar extends StatelessWidget {
  const _RevenueToolbar({
    required this.period,
    required this.viewMode,
    required this.onViewModeChanged,
    required this.onPeriodChanged,
    required this.onExportComplete,
    required this.onRefresh,
    required this.refreshing,
  });

  final ReportPeriod period;
  final _RevenueViewMode viewMode;
  final ValueChanged<_RevenueViewMode> onViewModeChanged;
  final ValueChanged<ReportPeriod> onPeriodChanged;
  final VoidCallback onExportComplete;
  final VoidCallback onRefresh;
  final bool refreshing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final filter = ReportPeriodFilter(
        period: period,
        onChanged: onPeriodChanged,
        labelBuilder: (preset) => switch (preset) {
          ReportPeriodPreset.today => 'Hari Ini',
          ReportPeriodPreset.last7Days => '7 Hari Terakhir',
          ReportPeriodPreset.thisMonth => 'Bulan Ini',
          ReportPeriodPreset.lastMonth => 'Bulan Lalu',
          ReportPeriodPreset.thisYear => 'Tahun Ini',
          ReportPeriodPreset.custom => 'Rentang Khusus',
        },
      );
      final actions = [
        _ExportButton(
          period: period,
          format: 'pdf',
          module: 'revenue',
          category: 'all',
          onComplete: onExportComplete,
        ),
        _ExportButton(
          period: period,
          format: 'xlsx',
          module: 'revenue',
          category: 'all',
          onComplete: onExportComplete,
        ),
      ];
      if (constraints.maxWidth >= 620) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: refreshing ? null : onRefresh,
              icon: const Icon(Icons.refresh),
            ),
            const SizedBox(width: 8),
            filter,
            const SizedBox(width: 16),
            SegmentedButton<_RevenueViewMode>(
              segments: const [
                ButtonSegment(
                  value: _RevenueViewMode.summary,
                  label: Text('Ringkasan'),
                ),
                ButtonSegment(
                  value: _RevenueViewMode.charts,
                  label: Text('Grafik'),
                ),
              ],
              selected: {viewMode},
              onSelectionChanged: (selected) =>
                  onViewModeChanged(selected.first),
            ),
            const Spacer(),
            actions.first,
            const SizedBox(width: 8),
            actions.last,
          ],
        );
      }
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          filter,
          SegmentedButton<_RevenueViewMode>(
            segments: const [
              ButtonSegment(
                value: _RevenueViewMode.summary,
                label: Text('Ringkasan'),
              ),
              ButtonSegment(
                value: _RevenueViewMode.charts,
                label: Text('Grafik'),
              ),
            ],
            selected: {viewMode},
            onSelectionChanged: (selected) => onViewModeChanged(selected.first),
          ),
          ...actions,
        ],
      );
    },
  );
}

class _RevenueChartsBody extends StatelessWidget {
  const _RevenueChartsBody({required this.summary, required this.query});
  final ReportSummary summary;
  final ReportQuery query;

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      ReportSection(
        title: 'Ringkasan Pendapatan',
        child: _RevenueSummarySection(summary: summary),
      ),
      const SizedBox(height: 28),
      _RevenueTrendCharts(query: query),
    ],
  );
}

class _RevenueTrendCharts extends ConsumerWidget {
  const _RevenueTrendCharts({required this.query});
  final ReportQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reportTrendsProvider(query));
    return state.when(
      loading: () => const ReportLoadingView(),
      error: (error, _) => ReportErrorView(
        error: error,
        showDetails: true,
        onRetry: () => ref.invalidate(reportTrendsProvider(query)),
      ),
      data: (items) => items.isEmpty
          ? const ReportSection(
              title: 'Tren Total Pendapatan',
              child: Text('Belum ada data tren untuk periode ini.'),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _RevenueLineChart(items: items, trendPeriod: query.trendPeriod),
                const SizedBox(height: 28),
                _RevenueCompositionChart(
                  items: items,
                  trendPeriod: query.trendPeriod,
                ),
                const SizedBox(height: 16),
                ExpansionTile(
                  title: const Text('Lihat Detail Data Tren'),
                  children: [
                    _RevenueTrendTable(
                      items: items,
                      trendPeriod: query.trendPeriod,
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _RevenueLineChart extends StatelessWidget {
  const _RevenueLineChart({required this.items, required this.trendPeriod});
  final List<RevenueTrendItem> items;
  final String trendPeriod;

  @override
  Widget build(BuildContext context) {
    final spots = [
      for (var index = 0; index < items.length; index++)
        if (items[index].totalRevenue != null)
          FlSpot(index.toDouble(), items[index].totalRevenue!),
    ];
    return ReportSection(
      title: 'Tren Total Pendapatan',
      child: SizedBox(
        height: 280,
        child: spots.isEmpty
            ? const Center(child: Text('Data total pendapatan tidak tersedia.'))
            : LineChart(
                LineChartData(
                  minX: 0,
                  maxX: (items.length - 1).toDouble(),
                  gridData: const FlGridData(show: true),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) => spots
                          .map(
                            (spot) => LineTooltipItem(
                              '${revenueTrendPeriodLabel(items[spot.x.toInt()].period, trendPeriod)}\n${formatRupiahValue(spot.y.toStringAsFixed(2))}',
                              const TextStyle(color: Colors.white),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  titlesData: _chartTitles(items, trendPeriod, showY: true),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: false,
                      color: AppColors.primary,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _RevenueCompositionChart extends StatelessWidget {
  const _RevenueCompositionChart({
    required this.items,
    required this.trendPeriod,
  });
  final List<RevenueTrendItem> items;
  final String trendPeriod;

  @override
  Widget build(BuildContext context) {
    final complete = items
        .where(
          (item) =>
              item.productRevenue != null &&
              item.membershipRevenue != null &&
              item.visitRevenue != null,
        )
        .toList();
    return ReportSection(
      title: 'Komposisi Pendapatan',
      child: complete.isEmpty
          ? const Text('Komposisi pendapatan tidak tersedia.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 280,
                  child: BarChart(
                    BarChartData(
                      gridData: const FlGridData(show: true),
                      borderData: FlBorderData(show: false),
                      titlesData: _chartTitles(
                        complete,
                        trendPeriod,
                        showY: true,
                      ),
                      barGroups: [
                        for (var index = 0; index < complete.length; index++)
                          BarChartGroupData(
                            x: index,
                            barRods: [
                              BarChartRodData(
                                fromY: 0,
                                toY: complete[index].productRevenue!,
                                color: AppColors.primary,
                                width: 18,
                              ),
                              BarChartRodData(
                                fromY: complete[index].productRevenue!,
                                toY:
                                    complete[index].productRevenue! +
                                    complete[index].membershipRevenue!,
                                color: AppColors.info,
                                width: 18,
                              ),
                              BarChartRodData(
                                fromY:
                                    complete[index].productRevenue! +
                                    complete[index].membershipRevenue!,
                                toY:
                                    complete[index].totalRevenue ??
                                    complete[index].productRevenue! +
                                        complete[index].membershipRevenue! +
                                        complete[index].visitRevenue!,
                                color: AppColors.warning,
                                width: 18,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Wrap(
                  spacing: 16,
                  children: [
                    Text('■ Produk'),
                    Text('■ Membership'),
                    Text('■ Kunjungan'),
                  ],
                ),
              ],
            ),
    );
  }
}

class _RevenueTrendTable extends StatelessWidget {
  const _RevenueTrendTable({required this.items, required this.trendPeriod});
  final List<RevenueTrendItem> items;
  final String trendPeriod;

  @override
  Widget build(BuildContext context) => AppDataTable<RevenueTrendItem>(
    items: items,
    columns: [
      AppTableColumn(
        label: 'Periode',
        width: 160,
        cell: (item, _) =>
            Text(revenueTrendPeriodLabel(item.period, trendPeriod)),
      ),
      _moneyColumn(
        'Pendapatan Produk',
        (item) => item.productRevenue,
        width: 190,
      ),
      _moneyColumn(
        'Pendapatan Membership',
        (item) => item.membershipRevenue,
        width: 210,
      ),
      _moneyColumn(
        'Pendapatan Kunjungan',
        (item) => item.visitRevenue,
        width: 200,
      ),
      _moneyColumn('Total Pendapatan', (item) => item.totalRevenue, width: 180),
    ],
  );
}

FlTitlesData _chartTitles(
  List<RevenueTrendItem> items,
  String trendPeriod, {
  required bool showY,
}) => FlTitlesData(
  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
  leftTitles: AxisTitles(
    sideTitles: SideTitles(showTitles: showY, reservedSize: 72),
  ),
  bottomTitles: AxisTitles(
    sideTitles: SideTitles(
      showTitles: true,
      reservedSize: 42,
      getTitlesWidget: (value, meta) {
        final index = value.toInt();
        if (index < 0 || index >= items.length) return const SizedBox.shrink();
        return SideTitleWidget(
          meta: meta,
          child: Text(
            revenueTrendPeriodLabel(items[index].period, trendPeriod),
            style: const TextStyle(fontSize: 10),
          ),
        );
      },
    ),
  ),
);

class _RevenueProfitabilitySection extends StatelessWidget {
  const _RevenueProfitabilitySection({required this.summary});
  final ReportSummary summary;

  @override
  Widget build(BuildContext context) => ReportSection(
    title: 'Profitabilitas Produk',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!summary.hppComplete)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'HPP belum lengkap. Total HPP dan profit ditampilkan sebagai tidak tersedia.',
              style: TextStyle(color: AppColors.warning),
            ),
          ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _MetricCard(label: 'HPP Produk Terjual', value: summary.totalHpp),
            _MetricCard(
              label: 'Laba Kotor Produk',
              value: summary.productProfit,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'HPP Produk Terjual: biaya perolehan produk yang telah terjual.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textSecondary),
        ),
        Text(
          'Laba Kotor Produk: pendapatan produk dikurangi HPP produk.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

class _RevenueVolumeSection extends StatelessWidget {
  const _RevenueVolumeSection({required this.summary});
  final ReportSummary summary;

  @override
  Widget build(BuildContext context) => ReportSection(
    title: 'Volume Operasional',
    child: Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _VolumeMetric(
          label: 'Member dengan Pembayaran',
          value: summary.membersWithPayment,
        ),
        _VolumeMetric(
          label: 'Kunjungan Non-member',
          value: summary.nonMemberVisits,
        ),
        _VolumeMetric(
          label: 'Unit Produk Terjual',
          value: summary.productUnitsSold,
        ),
      ],
    ),
  );
}

class _RevenueTrendSection extends ConsumerWidget {
  const _RevenueTrendSection({required this.query});
  final ReportQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reportTrendsProvider(query));
    return ReportSection(
      title: 'Tren Pendapatan',
      child: state.when(
        loading: () => const LinearProgressIndicator(),
        error: (error, _) =>
            Text('Gagal memuat tren: ${describeException(error)}'),
        data: (items) => items.isEmpty
            ? const Text('Belum ada data tren untuk periode ini.')
            : AppDataTable<RevenueTrendItem>(
                items: items,
                columns: [
                  AppTableColumn(
                    label: 'Periode',
                    width: 160,
                    cell: (item, _) => Text(
                      revenueTrendPeriodLabel(item.period, query.trendPeriod),
                    ),
                  ),
                  _moneyColumn(
                    'Pendapatan Produk',
                    (item) => item.productRevenue,
                    width: 190,
                  ),
                  _moneyColumn(
                    'Pendapatan Membership',
                    (item) => item.membershipRevenue,
                    width: 210,
                  ),
                  _moneyColumn(
                    'Pendapatan Kunjungan',
                    (item) => item.visitRevenue,
                    width: 200,
                  ),
                  _moneyColumn(
                    'Total Pendapatan',
                    (item) => item.totalRevenue,
                    width: 180,
                  ),
                ],
              ),
      ),
    );
  }
}

@visibleForTesting
String revenueTrendPeriodLabel(String value, String trendPeriod) {
  final daily = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  final monthly = RegExp(r'^\d{4}-\d{2}$');
  if (daily.hasMatch(value)) {
    final parts = value.split('-');
    return '${parts[2]}-${parts[1]}-${parts[0]}';
  }
  if (monthly.hasMatch(value)) {
    final parts = value.split('-');
    return '${parts[1]}-${parts[0]}';
  }
  return value.isEmpty ? 'Periode tidak tersedia' : value;
}

class _RevenueComparisonSection extends ConsumerWidget {
  const _RevenueComparisonSection({required this.query});
  final ReportQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reportComparisonProvider(query));
    return ReportSection(
      title: 'Perbandingan Periode',
      child: state.when(
        loading: () => const LinearProgressIndicator(),
        error: (error, _) =>
            Text('Gagal memuat perbandingan: ${describeException(error)}'),
        data: (item) => AppDataTable<RevenueComparison>(
          items: [item],
          columns: [
            AppTableColumn(
              label: 'Periode',
              width: 140,
              cell: (value, _) =>
                  Text(revenueComparisonPeriodLabel(value.period)),
            ),
            _moneyColumn('Saat Ini', (value) => value.current),
            _moneyColumn('Sebelumnya', (value) => value.previous),
            _moneyColumn('Selisih', (value) => value.difference),
            AppTableColumn(
              label: 'Perubahan',
              width: 130,
              cell: (value, _) => Text(_comparisonChangeLabel(value)),
            ),
            AppTableColumn(
              label: 'Arah',
              width: 120,
              cell: (value, _) =>
                  Text(_comparisonDirectionLabel(value.direction)),
            ),
          ],
        ),
      ),
    );
  }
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

String _comparisonChangeLabel(RevenueComparison value) {
  if (value.percentageChange != null) {
    return '${value.percentageChange}%';
  }
  final current = value.current;
  final previous = value.previous;
  if (current == null || previous == null) return 'Tidak tersedia';
  if (previous == 0 && current > 0) return 'Baru';
  if (previous == 0 && current == 0) return 'Tidak ada perubahan';
  return 'Tidak tersedia';
}

@visibleForTesting
String revenueComparisonPeriodLabel(String identifier) => switch (identifier) {
  'daily' => 'Harian',
  'weekly' => 'Mingguan',
  'monthly' => 'Bulanan',
  'yearly' => 'Tahunan',
  'custom' => 'Rentang Khusus',
  _ => 'Periode laporan',
};

String _comparisonDirectionLabel(String direction) => switch (direction) {
  'naik' => 'Naik',
  'turun' => 'Turun',
  'tetap' => 'Tetap',
  _ => direction,
};

class _SummaryContent extends StatelessWidget {
  const _SummaryContent({required this.summary});
  final ReportSummary summary;
  @override
  Widget build(BuildContext context) => Column(
    key: reportSummaryContentKey,
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Laporan Pendapatan',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Pendapatan transaksi berhasil dan performa penjualan produk.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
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
      _FeaturedRevenueCard(value: summary.totalRevenue),
      const SizedBox(height: 16),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _MetricCard(
            label: 'Pendapatan Produk',
            value: summary.productRevenue,
          ),
          _MetricCard(
            label: 'Pendapatan Membership',
            value: summary.membershipRevenue,
          ),
          _MetricCard(
            label: 'Pendapatan Kunjungan',
            value: summary.visitRevenue,
          ),
        ],
      ),
      const SizedBox(height: 28),
      ReportSection(
        title: 'Profitabilitas Produk',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _MetricCard(
                  label: 'HPP Produk Terjual',
                  value: summary.totalHpp,
                ),
                _MetricCard(
                  label: 'Laba Kotor Produk',
                  value: summary.productProfit,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'HPP Produk Terjual: biaya perolehan produk yang telah terjual.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            Text(
              'Laba Kotor Produk: pendapatan produk dikurangi HPP produk.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
      const SizedBox(height: 28),
      ReportSection(
        title: 'Volume Operasional',
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _VolumeMetric(
              label: 'Member dengan Pembayaran',
              value: summary.membersWithPayment,
            ),
            _VolumeMetric(
              label: 'Kunjungan Non-member',
              value: summary.nonMemberVisits,
            ),
            _VolumeMetric(
              label: 'Unit Produk Terjual',
              value: summary.productUnitsSold,
            ),
          ],
        ),
      ),
    ],
  );
}

class _FeaturedRevenueCard extends StatelessWidget {
  const _FeaturedRevenueCard({required this.value});
  final double? value;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.primary.withValues(alpha: .7)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total Pendapatan',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          value == null
              ? 'Tidak tersedia'
              : formatRupiahValue(value!.toStringAsFixed(2)),
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Pendapatan dari seluruh transaksi berhasil pada periode terpilih.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

class _VolumeMetric extends StatelessWidget {
  const _VolumeMetric({required this.label, required this.value});
  final String label;
  final int value;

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
              '$value',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ExportButton extends ConsumerWidget {
  const _ExportButton({
    required this.period,
    required this.format,
    required this.module,
    required this.category,
    required this.onComplete,
  });
  final ReportPeriod period;
  final String format;
  final String module;
  final String category;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context, WidgetRef ref) => OutlinedButton(
    onPressed: () => _export(context, ref),
    child: Text('Ekspor ${format.toUpperCase()}'),
  );

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    try {
      final response = await ref
          .read(reportRepositoryProvider)
          .export(
            format: format,
            module: module,
            category: category,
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
          title: 'Ekspor Berhasil Dibuat',
          message: 'Ekspor server berhasil dibuat, tetapi file lokal tidak disimpan.',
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
        title: 'Ekspor Gagal',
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
    required this.initialTransactionCategory,
    required this.productOnly,
    required this.productPage,
    required this.onProductPageChanged,
    required this.onTransactionCategoryChanged,
  });
  final ReportSummary summary;
  final ReportQuery query;
  final ReportTab activeTab;
  final String initialTransactionCategory;
  final bool productOnly;
  final int productPage;
  final ValueChanged<int> onProductPageChanged;
  final ValueChanged<String> onTransactionCategoryChanged;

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
          ReportTab.transactions => _TransactionSection(
            query: query,
            initialCategory: initialTransactionCategory,
            productOnly: productOnly,
            onCategoryChanged: onTransactionCategoryChanged,
          ),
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
        ReportSection(
          title: 'Trend Pendapatan',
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
        ReportSection(
          title: 'Perbandingan Periode',
          child: comparison.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) =>
                Text('Gagal memuat perbandingan: ${describeException(e)}'),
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
    return ReportSection(
      title: 'Analisis Produk',
      child: state.when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) => Text('Gagal memuat produk: ${describeException(e)}'),
        data: (result) => result.items.isEmpty
            ? const Text('Belum ada data penjualan produk pada periode ini.')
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
                        label: 'Unit Terjual',
                        width: 90,
                        numeric: true,
                        cell: (i, _) => Text('${i.unitsSold}'),
                      ),
                      _moneyColumn('Pendapatan', (i) => i.revenue),
                      _moneyColumn('HPP', (i) => i.hpp),
                      _moneyColumn('Laba Kotor', (i) => i.profit),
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
    return ReportSection(
      title: 'Metode Pembayaran',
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

AppTableColumn<T> _moneyColumn<T>(
  String label,
  double? Function(T) value, {
  double width = 140,
}) => AppTableColumn<T>(
  label: label,
  width: width,
  numeric: true,
  cell: (item, _) => Text(
    value(item) == null
        ? 'Tidak tersedia'
        : formatRupiahValue(value(item)!.toStringAsFixed(2)),
    textAlign: TextAlign.right,
  ),
);

@visibleForTesting
String revenuePaymentMethodLabel(String method) =>
    switch (method.toLowerCase()) {
      'tunai' => 'Tunai',
      'qris' => 'QRIS',
      _ => method.isEmpty ? 'Tidak tersedia' : method,
    };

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
              : 'Kunjungan',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        items.isEmpty
            ? const Text('Belum ada transaksi berhasil pada kategori ini.')
            : AppDataTable<PaymentMethodItem>(
                items: items,
                columns: [
                  AppTableColumn(
                    label: 'Metode Pembayaran',
                    width: 180,
                    cell: (i, _) => Text(revenuePaymentMethodLabel(i.method)),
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
