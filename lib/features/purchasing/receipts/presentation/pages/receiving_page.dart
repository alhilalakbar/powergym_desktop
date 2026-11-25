import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/features/purchasing/stock_purchases/data/models/stock_purchase_models.dart';
import 'package:powergym_desktop/features/purchasing/stock_purchases/presentation/providers/stock_purchase_providers.dart';

class ReceivingPage extends ConsumerStatefulWidget {
  const ReceivingPage({super.key});
  @override
  ConsumerState<ReceivingPage> createState() => _ReceivingPageState();
}

class _ReceivingPageState extends ConsumerState<ReceivingPage> {
  int page = 1;
  String search = '';
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = PurchaseReceiptListQuery(
      page: page,
      search: search.trim().isEmpty ? null : search.trim(),
    );
    final state = ref.watch(purchaseReceiptListProvider(query));
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TransactionToolbar(
            leading: IconButton(
              tooltip: 'Refresh',
              onPressed: state.isLoading
                  ? null
                  : () => ref.invalidate(purchaseReceiptListProvider(query)),
              icon: const Icon(Icons.refresh),
            ),
            search: TextField(
              decoration: const InputDecoration(
                labelText: 'Cari kode penerimaan',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _ErrorState(
                error: error,
                retry: () => ref.invalidate(purchaseReceiptListProvider(query)),
              ),
              data: (result) => Column(
                children: [
                  Expanded(
                    child: result.items.isEmpty
                        ? Center(
                            child: Text(
                              search.trim().isEmpty
                                  ? 'Belum ada penerimaan barang.'
                                  : 'Penerimaan barang tidak ditemukan.',
                            ),
                          )
                        : AppDataTable<ReceiptModel>(
                            items: result.items,
                            columns: [
                              AppTableColumn(
                                label: 'Kode penerimaan',
                                width: 190,
                                cell: (item, _) => Text(item.code),
                              ),
                              AppTableColumn(
                                label: 'Pembelian',
                                width: 260,
                                cell: (item, _) =>
                                    _PurchaseIdentityCell(receipt: item),
                              ),
                              AppTableColumn(
                                label: 'Tanggal',
                                width: 210,
                                cell: (item, _) =>
                                    Text(formatApiDateTime(item.date)),
                              ),
                              AppTableColumn(
                                label: 'Jumlah jenis produk',
                                width: 130,
                                numeric: true,
                                cell: (item, _) =>
                                    Text('${item.details.length}'),
                              ),
                              AppTableColumn(
                                label: 'Total kuantitas',
                                width: 150,
                                numeric: true,
                                cell: (item, _) => Text(
                                  '${item.details.fold<int>(0, (sum, row) => sum + row.quantity)}',
                                ),
                              ),
                              AppTableColumn(
                                label: 'Aksi',
                                width: 100,
                                cell: (item, _) => IconButton(
                                  onPressed: () => _showDetail(context, item),
                                  icon: const Icon(Icons.visibility_outlined),
                                  tooltip: 'Detail',
                                ),
                              ),
                            ],
                          ),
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
          ),
        ],
      ),
    );
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        search = value;
        page = 1;
      });
    });
  }

  void _showDetail(BuildContext context, ReceiptModel receipt) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Detail ${receipt.code}'),
        content: SizedBox(
          width: 620,
          child: ListView(
            shrinkWrap: true,
            children: [
              Text('Pembelian: ${receipt.purchaseCode ?? '—'}'),
              Text('Supplier: ${receipt.supplierName ?? '—'}'),
              Text('Tanggal: ${formatApiDateTime(receipt.date)}'),
              Text('Catatan: ${receipt.note ?? '—'}'),
              const Divider(),
              ...receipt.details.map(
                (detail) => ListTile(
                  title: Text(
                    detail.productName?.isNotEmpty == true
                        ? detail.productName!
                        : 'Produk #${detail.productId}',
                  ),
                  subtitle: Text(
                    detail.productCode?.isNotEmpty == true
                        ? detail.productCode!
                        : 'Kode produk tidak tersedia',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Diterima: ${detail.quantity} unit'),
                      Text('Sisa batch FIFO: ${detail.remainingQuantity} unit'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

class _PurchaseIdentityCell extends StatelessWidget {
  const _PurchaseIdentityCell({required this.receipt});
  final ReceiptModel receipt;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        receipt.purchaseCode ?? 'Kode pembelian tidak tersedia',
        style: const TextStyle(fontWeight: FontWeight.w700),
        overflow: TextOverflow.ellipsis,
      ),
      Text(
        receipt.supplierName ?? 'Supplier tidak tersedia',
        style: Theme.of(context).textTheme.bodySmall,
        overflow: TextOverflow.ellipsis,
      ),
    ],
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.retry});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          error is AppException
              ? (error as AppException).userMessage
              : 'Gagal memuat penerimaan barang.',
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: retry, child: const Text('Coba lagi')),
      ],
    ),
  );
}
