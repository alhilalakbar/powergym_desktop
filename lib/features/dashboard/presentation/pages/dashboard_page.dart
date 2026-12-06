import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/core/theme/app_spacing.dart';
import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/features/dashboard/data/models/dashboard_models.dart';
import 'package:powergym_desktop/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:go_router/go_router.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  String _period = 'today';
  DateTimeRange? _customRange;
  String _ownerSection = 'summary';

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final role = user?.roleName ?? '';
    final dashboard = ref.watch(
      dashboardProvider(
        DashboardQuery(
          period: _period,
          start: _formatDate(_customRange?.start),
          end: _formatDate(_customRange?.end),
        ),
      ),
    );
    final lowStockProducts = role == 'Owner' || role == 'Admin'
        ? ref.watch(lowStockProductsProvider)
        : const AsyncData<List<ProductModel>>(<ProductModel>[]);
    ref.listen(dashboardProvider(_dashboardQuery), (_, next) {
      final error = next.error;
      if (error is UnauthorizedException) {
        ref.read(authControllerProvider.notifier).handleUnauthorized();
      }
    });

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          dashboard.when(
            loading: () => const _DashboardLoading(),
            error: (error, _) => _DashboardError(
              message: error is AppException
                  ? error.userMessage
                  : 'Dashboard tidak dapat dimuat.',
              onRetry: () => ref.invalidate(dashboardProvider(_dashboardQuery)),
            ),
            data: (data) => _DashboardContent(
              data: data,
              role: role,
              period: _period,
              onPeriodChanged: role == 'Owner'
                  ? (value) => _changePeriod(value)
                  : null,
              onCustomRangeRequested: role == 'Owner'
                  ? _selectCustomRange
                  : null,
              onRefresh: () =>
                  ref.invalidate(dashboardProvider(_dashboardQuery)),
              ownerSection: _ownerSection,
              onOwnerSectionChanged: (value) =>
                  setState(() => _ownerSection = value),
              lowStockProducts: lowStockProducts,
            ),
          ),
        ],
      ),
    );
  }

  DashboardQuery get _dashboardQuery => DashboardQuery(
    period: _period,
    start: _formatDate(_customRange?.start),
    end: _formatDate(_customRange?.end),
  );

  static String? _formatDate(DateTime? value) => value == null
      ? null
      : '${value.year.toString().padLeft(4, '0')}-'
            '${value.month.toString().padLeft(2, '0')}-'
            '${value.day.toString().padLeft(2, '0')}';

  void _changePeriod(String value) {
    setState(() {
      _period = value;
      if (value != 'custom') _customRange = null;
    });
  }

  Future<void> _selectCustomRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _customRange,
      helpText: 'Pilih periode dashboard',
      cancelText: 'Batal',
      confirmText: 'Terapkan',
    );
    if (!mounted || range == null) return;
    setState(() {
      _period = 'custom';
      _customRange = DateTimeRange(
        start: DateTime(range.start.year, range.start.month, range.start.day),
        end: DateTime(range.end.year, range.end.month, range.end.day),
      );
    });
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.data,
    required this.role,
    required this.period,
    required this.onPeriodChanged,
    required this.onCustomRangeRequested,
    required this.onRefresh,
    required this.ownerSection,
    required this.onOwnerSectionChanged,
    required this.lowStockProducts,
  });

  final DashboardData data;
  final String role;
  final String period;
  final ValueChanged<String>? onPeriodChanged;
  final VoidCallback? onCustomRangeRequested;
  final VoidCallback onRefresh;
  final String ownerSection;
  final ValueChanged<String> onOwnerSectionChanged;
  final AsyncValue<List<ProductModel>> lowStockProducts;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.role,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Periode: ${formatApiDateRange(data.period.start, data.period.end)}',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            if (onPeriodChanged != null)
              DropdownButton<String>(
                value: period,
                items: const [
                  DropdownMenuItem(value: 'today', child: Text('Hari ini')),
                  DropdownMenuItem(
                    value: 'last_7_days',
                    child: Text('7 hari terakhir'),
                  ),
                  DropdownMenuItem(
                    value: 'current_month',
                    child: Text('Bulan berjalan'),
                  ),
                  DropdownMenuItem(value: 'custom', child: Text('Custom')),
                ],
                onChanged: (value) {
                  if (value == 'custom') {
                    onCustomRangeRequested?.call();
                  } else if (value != null) {
                    onPeriodChanged!(value);
                  }
                },
              ),
            const SizedBox(width: AppSpacing.sm),
            IconButton(
              onPressed: onRefresh,
              tooltip: 'Refresh dashboard',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        if (role == 'Owner')
          _OwnerDashboard(
            data: data,
            section: ownerSection,
            onSectionChanged: onOwnerSectionChanged,
          )
        else if (role == 'Admin')
          _AdminDashboard(data: data)
        else
          _KasirDashboard(data: data),
        if (role == 'Owner' || role == 'Admin') ...[
          const SizedBox(height: AppSpacing.xl),
          _LowStockProductsPanel(products: lowStockProducts),
        ],
        if (data.alerts.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          _AlertPanel(alerts: data.alerts),
        ],
      ],
    );
  }
}

class _LowStockProductsPanel extends StatelessWidget {
  const _LowStockProductsPanel({required this.products});
  final AsyncValue<List<ProductModel>> products;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: products.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Text('Daftar stok minimum tidak dapat dimuat.'),
        data: (items) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Produk stok minimum',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/products?low_stock_only=true'),
                  child: const Text('Lihat Semua'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (items.isEmpty)
              const Text('Tidak ada produk pada stok minimum.')
            else
              ...items.map(
                (product) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('${product.name} (${product.code})'),
                      ),
                      Text(
                        'Stok ${product.stock} / Min ${product.minimumStock}',
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _OwnerDashboard extends StatelessWidget {
  const _OwnerDashboard({
    required this.data,
    required this.section,
    required this.onSectionChanged,
  });
  final DashboardData data;
  final String section;
  final ValueChanged<String> onSectionChanged;

  @override
  Widget build(BuildContext context) {
    final cards = switch (section) {
      'finance' => [
        _KpiCardData(
          'Total pendapatan',
          data.money('total_revenue'),
          Icons.account_balance_wallet_outlined,
        ),
        _KpiCardData(
          'Pendapatan produk',
          data.money('product_revenue'),
          Icons.point_of_sale_outlined,
        ),
        _KpiCardData(
          'Pendapatan membership',
          data.money('membership_revenue'),
          Icons.card_membership_outlined,
        ),
        _KpiCardData(
          'Pendapatan visit',
          data.money('visit_revenue'),
          Icons.directions_walk_outlined,
        ),
        _KpiCardData(
          'HPP',
          data.money('total_hpp'),
          Icons.receipt_long_outlined,
        ),
        _KpiCardData(
          'Keuntungan produk',
          data.productProfit == null
              ? 'Belum lengkap'
              : data.money('product_profit'),
          Icons.trending_up_outlined,
        ),
        _KpiCardData(
          'Total Nilai Pembelian',
          data.purchaseTotalValue,
          Icons.shopping_cart_outlined,
        ),
        _KpiCardData(
          'Pengeluaran Pembelian',
          data.purchaseExpenseAmount,
          Icons.payments_outlined,
        ),
        _KpiCardData(
          'Tagihan Belum Dibayar',
          data.purchaseOutstanding,
          Icons.account_balance_outlined,
        ),
      ],
      'operations' => [
        _KpiCardData(
          'Member baru',
          data.countDisplay('new_members'),
          Icons.person_add_outlined,
        ),
        _KpiCardData(
          'Membership aktif',
          data.countDisplay('active_members'),
          Icons.card_membership_outlined,
        ),
        _KpiCardData(
          'Check-in member',
          data.countDisplay('today_checkins'),
          Icons.login_outlined,
        ),
        _KpiCardData(
          'Kunjungan non-member',
          data.countDisplay('today_visits'),
          Icons.directions_walk_outlined,
        ),
        _KpiCardData(
          'Transaksi produk',
          data.countDisplay('product_transactions'),
          Icons.point_of_sale_outlined,
        ),
        _KpiCardData(
          'Request menunggu keputusan',
          data.countDisplay('pending_purchase_requests'),
          Icons.pending_actions_outlined,
        ),
      ],
      'inventory' => [
        _KpiCardData(
          'Total Produk Terdaftar',
          data.countDisplay('total_registered_products'),
          Icons.inventory_2_outlined,
        ),
        _KpiCardData(
          'Produk Aktif',
          data.countDisplay('total_active_products'),
          Icons.inventory_2_outlined,
        ),
        _KpiCardData(
          'Total unit stok',
          data.countDisplay('total_stock_units'),
          Icons.stacked_bar_chart_outlined,
        ),
        _KpiCardData(
          'Produk Stok Menipis',
          data.countDisplay('low_stock_products'),
          Icons.warning_amber_outlined,
        ),
        _KpiCardData(
          'Produk Stok Habis',
          data.countDisplay('out_of_stock_products'),
          Icons.remove_shopping_cart_outlined,
        ),
        _KpiCardData(
          'Request menunggu persetujuan',
          data.countDisplay('pending_purchase_requests'),
          Icons.pending_actions_outlined,
        ),
      ],
      _ => [
        _KpiCardData(
          'Total Member Terdaftar',
          data.countDisplay('total_registered_members'),
          Icons.people_outline,
        ),
        _KpiCardData(
          'Membership Berlaku',
          data.countDisplay('valid_memberships'),
          Icons.card_membership_outlined,
        ),
        _KpiCardData(
          'Membership Kedaluwarsa',
          data.countDisplay('expired_memberships'),
          Icons.event_busy_outlined,
        ),
        _KpiCardData(
          'Total pendapatan',
          data.money('total_revenue'),
          Icons.account_balance_wallet_outlined,
        ),
        _KpiCardData(
          'Transaksi produk',
          data.countDisplay('product_transactions'),
          Icons.point_of_sale_outlined,
        ),
        _KpiCardData(
          'Member aktif',
          data.countDisplay('active_members'),
          Icons.people_outline,
        ),
        _KpiCardData(
          'Check-in hari ini',
          data.countDisplay('today_checkins'),
          Icons.login_outlined,
        ),
        _KpiCardData(
          'Request menunggu persetujuan',
          data.countDisplay('pending_purchase_requests'),
          Icons.pending_actions_outlined,
        ),
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'summary', label: Text('Ringkasan')),
            ButtonSegment(value: 'finance', label: Text('Keuangan')),
            ButtonSegment(value: 'operations', label: Text('Operasional')),
            ButtonSegment(
              value: 'inventory',
              label: Text('Persediaan & Pengadaan'),
            ),
          ],
          selected: {section},
          onSelectionChanged: (value) => onSectionChanged(value.first),
        ),
        const SizedBox(height: AppSpacing.md),
        _KpiGrid(cards: cards),
      ],
    );
  }
}

class _AdminDashboard extends StatelessWidget {
  const _AdminDashboard({required this.data});
  final DashboardData data;

  @override
  Widget build(BuildContext context) => _KpiGrid(
    cards: [
      _KpiCardData(
        'Produk dengan Stok Menipis',
        data.countDisplay('low_stock_products'),
        Icons.warning_amber_outlined,
      ),
      _KpiCardData(
        'Permintaan Menunggu Persetujuan',
        data.countDisplay('pending_purchase_requests'),
        Icons.pending_actions_outlined,
      ),
      _KpiCardData(
        'Permintaan Disetujui',
        data.countDisplay('approved_purchase_requests'),
        Icons.check_circle_outline,
      ),
      _KpiCardData(
        'Permintaan Ditolak',
        data.countDisplay('rejected_purchase_requests'),
        Icons.cancel_outlined,
      ),
      _KpiCardData(
        'Produk aktif',
        data.countDisplay('total_active_products'),
        Icons.inventory_2_outlined,
      ),
      _KpiCardData(
        'Total unit stok',
        data.countDisplay('total_stock_units'),
        Icons.stacked_bar_chart_outlined,
      ),
    ],
  );
}

class _KasirDashboard extends StatelessWidget {
  const _KasirDashboard({required this.data});
  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final visits =
        (data.kpis['visits'] as Map?)?.cast<String, dynamic>() ?? const {};
    return _KpiGrid(
      cards: [
        _KpiCardData(
          'Member aktif',
          data.countDisplay('active_members'),
          Icons.people_outline,
        ),
        _KpiCardData(
          'Check-in hari ini',
          data.countDisplay('today_checkins'),
          Icons.login_outlined,
        ),
        _KpiCardData(
          'Total Kunjungan',
          '${visits['total_visits'] ?? 0}',
          Icons.directions_walk_outlined,
          detail:
              'Berhasil ${visits['successful_visits'] ?? 0} - Menunggu ${visits['pending_visits'] ?? 0} - Dibatalkan ${visits['cancelled_visits'] ?? 0}',
        ),
        _KpiCardData(
          'Penjualan berhasil',
          _moneyFrom(data.kpis['sales'], 'successful_amount'),
          Icons.point_of_sale_outlined,
        ),
        _KpiCardData(
          'Membership berhasil',
          _moneyFrom(data.kpis['membership_payments'], 'successful_amount'),
          Icons.card_membership_outlined,
        ),
      ],
    );
  }

  static String _moneyFrom(Object? source, String key) {
    final value = (source as Map?)?[key];
    return value == null ? '—' : formatRupiahValue('$value');
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.cards});
  final List<_KpiCardData> cards;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 1200
          ? 3
          : constraints.maxWidth >= 760
          ? 2
          : 1;
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: cards.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
          childAspectRatio: 2.2,
        ),
        itemBuilder: (_, index) => _KpiCard(data: cards[index]),
      );
    },
  );
}

class _KpiCardData {
  const _KpiCardData(this.label, this.value, this.icon, {this.detail});
  final String label;
  final String value;
  final IconData icon;
  final String? detail;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.data});
  final _KpiCardData data;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Icon(data.icon, color: AppColors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  data.label,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  data.value,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: AppColors.textPrimary),
                ),
                if (data.detail != null)
                  Text(
                    data.detail!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _AlertPanel extends StatelessWidget {
  const _AlertPanel({required this.alerts});
  final List<DashboardAlert> alerts;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Peringatan', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          ...alerts.map(
            (alert) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 18,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(alert.message)),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();
  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(AppSpacing.xxl),
      child: CircularProgressIndicator(),
    ),
  );
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    ),
  );
}
