import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/core/navigation/app_navigation.dart';
import 'package:powergym_desktop/features/purchasing/stock_purchases/data/models/stock_purchase_models.dart';
import 'package:powergym_desktop/features/purchasing/shared/presentation/widgets/purchase_status_badge.dart';
import 'package:powergym_desktop/features/purchasing/stock_purchases/presentation/providers/stock_purchase_providers.dart';
import 'package:powergym_desktop/features/purchasing/stock_purchases/presentation/pages/stock_purchase_detail_page.dart';
import 'package:powergym_desktop/shared/utils/ui_copy.dart';

class StockPurchasesPage extends ConsumerStatefulWidget {
  const StockPurchasesPage({super.key});

  @override
  ConsumerState<StockPurchasesPage> createState() => _StockPurchasesPageState();
}

class _StockPurchasesPageState extends ConsumerState<StockPurchasesPage> {
  StockPurchaseListFilter filter = const StockPurchaseListFilter();

  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _changeFilter(StockPurchaseListFilter next) {
    setState(() => filter = next.copyWith(page: 1));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(stockPurchaseListProvider(filter));
    final role = ref.read(authControllerProvider).user?.navigationRole;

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
                      : () => ref.invalidate(stockPurchaseListProvider(filter)),
                  icon: const Icon(Icons.refresh),
                ),
                const SizedBox(width: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'berjalan', label: Text('Berjalan')),
                    ButtonSegment(value: 'riwayat', label: Text('Riwayat')),
                    ButtonSegment(value: 'semua', label: Text('Semua')),
                  ],
                  selected: {filter.lifecycle},
                  onSelectionChanged: (value) => setState(() {
                    filter = filter.copyWith(lifecycle: value.first, page: 1);
                  }),
                ),
              ],
            ),
            filters: [
              SizedBox(
                width: 190,
                child: _statusFilter(
                  label: 'Penerimaan',
                  value: filter.receiptStatus,
                  items: const {
                    'belum_diterima': 'Belum diterima',
                    'diterima_sebagian': 'Diterima sebagian',
                    'selesai_diterima': 'Selesai diterima',
                  },
                  onChanged: (value) => _changeFilter(
                    filter.copyWith(
                      receiptStatus: value,
                      clearReceiptStatus: value == null,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 170,
                child: _statusFilter(
                  label: 'Status pembelian',
                  value: filter.purchaseStatus,
                  items: const {
                    'draft': 'Draft',
                    'dipesan': 'Dipesan',
                    'dibatalkan': 'Dibatalkan',
                  },
                  onChanged: (value) => _changeFilter(
                    filter.copyWith(
                      purchaseStatus: value,
                      clearPurchaseStatus: value == null,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 150,
                child: _statusFilter(
                  label: 'Pembayaran',
                  value: filter.paymentStatus,
                  items: const {'belum_lunas': 'Belum lunas', 'lunas': 'Lunas'},
                  onChanged: (value) => _changeFilter(
                    filter.copyWith(
                      paymentStatus: value,
                      clearPaymentStatus: value == null,
                    ),
                  ),
                ),
              ),
            ],
            center: role == NavigationRole.admin
                ? FilledButton.icon(
                    onPressed: () =>
                        showDialog<Object?>(
                          context: context,
                          builder: (_) => const StockPurchaseFormDialog(),
                        ).then((result) {
                          if (!mounted || result == null) return;

                          ref.invalidate(stockPurchaseListProvider(filter));

                          if (!context.mounted) return;

                          final message = result is StockPurchaseModel
                              ? 'Pembelian ${result.code} berhasil dibuat.'
                              : 'Pembelian stok berhasil diperbarui.';

                          AppFeedback.showSuccess(
                            context,
                            title: 'Pembelian Tersimpan',
                            message: message,
                          );
                        }),
                    icon: const Icon(Icons.add),
                    label: const Text('Buat Pembelian'),
                  )
                : null,
            search: TextField(
              decoration: const InputDecoration(
                labelText: 'Cari kode pembelian',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: _onSearchChanged,
            ),
          ),

          const SizedBox(height: 20),

          ref
              .watch(pendingPurchaseOperationProvider)
              .when(
                loading: () => const SizedBox.shrink(),
                error: (error, _) => Text(
                  'Operasi tertunda tidak dapat dibaca: '
                  '${describeException(error)}',
                ),
                data: (pending) => pending == null
                    ? const SizedBox.shrink()
                    : _PendingPurchaseBanner(
                        onResume: () async {
                          try {
                            final purchase = await ref
                                .read(stockPurchaseMutationProvider.notifier)
                                .resumePending();

                            if (!context.mounted) return;

                            await AppFeedback.showSuccess(
                              context,
                              title: 'Operasi Dipulihkan',
                              message:
                                  'Pembelian ${purchase.code} berhasil dipulihkan.',
                            );
                          } catch (error) {
                            if (!context.mounted) return;

                            await AppFeedback.showException(
                              context,
                              title: 'Gagal Memulihkan Pembelian',
                              error: error,
                            );
                          }
                        },
                        onDiscard: () async {
                          final confirmed = await AppFeedback.confirm(
                            context,
                            title: 'Hapus operasi tertunda?',
                            message: 'Ini hanya menghapus state lokal. Jika server sudah memproses transaksi, tindakan ini tidak membatalkannya.',
                            cancelLabel: 'Tetap simpan',
                            confirmLabel: 'Hapus state lokal',
                            destructive: true,
                          );

                          if (confirmed == true) {
                            await ref
                                .read(stockPurchaseMutationProvider.notifier)
                                .discardPending();
                          }
                        },
                      ),
              ),

          const SizedBox(height: 12),

          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _ErrorState(
                error: error,
                onRetry: () =>
                    ref.invalidate(stockPurchaseListProvider(filter)),
              ),
              data: (result) => _body(context, result),
            ),
          ),
        ],
      ),
    );
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();

    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;

      setState(() => filter = filter.copyWith(search: value, page: 1));
    });
  }

  Widget _statusFilter({
    required String label,
    required String? value,
    required Map<String, String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String?>(
      isExpanded: true,
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('Semua')),
        ...items.entries.map(
          (entry) => DropdownMenuItem<String?>(
            value: entry.key,
            child: Text(entry.value),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _body(BuildContext context, PageResult<StockPurchaseModel> result) {
    if (result.items.isEmpty) {
      final hasCriteria =
          (filter.search ?? '').trim().isNotEmpty ||
          filter.lifecycle != 'semua' ||
          filter.receiptStatus != null ||
          filter.purchaseStatus != null ||
          filter.paymentStatus != null;

      return Center(
        child: Text(
          UiCopy.emptyList(
            entity: 'Pembelian stok',
            hasCriteria: hasCriteria,
            initialMessage: 'Belum ada pembelian stok.',
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: AppDataTable<StockPurchaseModel>(
            items: result.items,
            columns: [
              AppTableColumn(
                label: 'Kode pembelian',
                width: 190,
                cell: (item, _) => Text(
                  item.code,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              AppTableColumn(
                label: 'Tanggal',
                width: 205,
                cell: (item, _) => Text(formatApiDateTime(item.purchaseDate)),
              ),
              AppTableColumn(
                label: 'Supplier',
                width: 190,
                cell: (item, _) => Text(item.supplier?.name ?? '—'),
              ),
              AppTableColumn(
                label: 'Permintaan',
                width: 190,
                cell: (item, _) => Text(item.request?.code ?? '—'),
              ),
              AppTableColumn(
                label: 'Total',
                width: 145,
                numeric: true,
                cell: (item, _) => Text(
                  formatRupiahValue(item.total),
                  textAlign: TextAlign.right,
                ),
              ),
              AppTableColumn(
                label: 'Pembayaran',
                width: 140,
                cell: (item, _) => PurchaseStatusBadge(item.paymentStatus),
              ),
              AppTableColumn(
                label: 'Penerimaan',
                width: 170,
                cell: (item, _) => PurchaseStatusBadge(item.receiptStatus),
              ),
              AppTableColumn(
                label: 'Status',
                width: 120,
                cell: (item, _) => PurchaseStatusBadge(item.purchaseStatus),
              ),
              AppTableColumn(
                label: 'Aksi',
                width: 80,
                cell: (item, _) => IconButton(
                  tooltip: 'Detail',
                  icon: const Icon(Icons.visibility_outlined),
                  onPressed: () => context.go('/stock-purchases/${item.id}'),
                ),
              ),
            ],
          ),
        ),
        AppTablePagination(
          meta: result.meta,
          onPrevious: result.meta.currentPage > 1
              ? () => setState(
                  () => filter = filter.copyWith(page: filter.page - 1),
                )
              : null,
          onNext: result.meta.currentPage < result.meta.lastPage
              ? () => setState(
                  () => filter = filter.copyWith(page: filter.page + 1),
                )
              : null,
        ),
      ],
    );
  }
}

class _PendingPurchaseBanner extends StatelessWidget {
  const _PendingPurchaseBanner({
    required this.onResume,
    required this.onDiscard,
  });

  final VoidCallback onResume;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Ada operasi create pembelian yang belum diketahui hasilnya.',
            ),
          ),
          TextButton(
            onPressed: onDiscard,
            child: const Text('Hapus state lokal'),
          ),
          FilledButton(onPressed: onResume, child: const Text('Lanjutkan')),
        ],
      ),
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          error is AppException
              ? (error as AppException).userMessage
              : 'Pembelian stok tidak dapat dimuat.',
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
      ],
    ),
  );
}
