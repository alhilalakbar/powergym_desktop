import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/purchasing/shared/presentation/widgets/purchase_status_badge.dart';
import 'package:powergym_desktop/features/purchasing/requests/presentation/dialogs/purchase_document_preview_dialog.dart';
import 'package:powergym_desktop/features/purchasing_reports/data/models/purchasing_report_models.dart';
import 'package:powergym_desktop/features/purchasing_reports/presentation/providers/purchasing_report_providers.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';

class PurchasingReportsPage extends ConsumerStatefulWidget {
  const PurchasingReportsPage({super.key});
  @override
  ConsumerState<PurchasingReportsPage> createState() =>
      _PurchasingReportsPageState();
}

class _PurchasingReportsPageState extends ConsumerState<PurchasingReportsPage> {
  PurchasingReportFilter filter = const PurchasingReportFilter();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(purchasingReportListProvider(filter));
    final suppliers = ref.watch(purchasingReportSupplierProvider);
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
                      : () => ref.invalidate(
                          purchasingReportListProvider(filter),
                        ),
                  icon: const Icon(Icons.refresh),
                ),
                const SizedBox(width: 8),
                _periodPreset(),
              ],
            ),
            filters: [
              SizedBox(width: 170, child: _supplierFilter(suppliers)),
              _statusFilter(
                'Penerimaan',
                filter.receiptStatus,
                const {
                  'belum_diterima': 'Belum diterima',
                  'diterima_sebagian': 'Diterima sebagian',
                  'selesai_diterima': 'Selesai diterima',
                },
                (v) => _update(receiptStatus: v, clearReceiptStatus: v == null),
              ),
              _statusFilter(
                'Pembayaran',
                filter.paymentStatus,
                const {'belum_lunas': 'Belum lunas', 'lunas': 'Lunas'},
                (v) => _update(paymentStatus: v, clearPaymentStatus: v == null),
              ),
              _statusFilter(
                'Status',
                filter.purchaseStatus,
                const {
                  'draft': 'Draft',
                  'dipesan': 'Dipesan',
                  'dibatalkan': 'Dibatalkan',
                },
                (v) =>
                    _update(purchaseStatus: v, clearPurchaseStatus: v == null),
              ),
            ],
            search: _searchInput(),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _ExportButton(page: this, format: 'pdf'),
              const SizedBox(width: 8),
              _ExportButton(page: this, format: 'xlsx'),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _ErrorState(
                error: e,
                retry: () =>
                    ref.invalidate(purchasingReportListProvider(filter)),
              ),
              data: _data,
            ),
          ),
        ],
      ),
    );
  }

  void _update({
    String? search,
    String? dateFrom,
    String? dateTo,
    String? receiptStatus,
    String? paymentStatus,
    String? purchaseStatus,
    int? supplierId,
    bool clearSearch = false,
    bool clearDateFrom = false,
    bool clearDateTo = false,
    bool clearReceiptStatus = false,
    bool clearPaymentStatus = false,
    bool clearPurchaseStatus = false,
  }) => setState(
    () => filter = filter.copyWith(
      page: 1,
      search: search,
      dateFrom: dateFrom,
      dateTo: dateTo,
      receiptStatus: receiptStatus,
      paymentStatus: paymentStatus,
      purchaseStatus: purchaseStatus,
      supplierId: supplierId,
      clearSearch: clearSearch,
      clearDateFrom: clearDateFrom,
      clearDateTo: clearDateTo,
      clearReceiptStatus: clearReceiptStatus,
      clearPaymentStatus: clearPaymentStatus,
      clearPurchaseStatus: clearPurchaseStatus,
    ),
  );
  Widget _periodPreset() => SizedBox(
    width: 180,
    child: DropdownButtonFormField<String>(
      initialValue: null,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Periode'),
      items: const [
        DropdownMenuItem(value: 'today', child: Text('Hari ini')),
        DropdownMenuItem(value: 'yesterday', child: Text('Kemarin')),
        DropdownMenuItem(value: 'week', child: Text('Minggu ini')),
        DropdownMenuItem(value: 'last7', child: Text('7 hari terakhir')),
        DropdownMenuItem(value: 'month', child: Text('Bulan ini')),
        DropdownMenuItem(value: 'lastMonth', child: Text('Bulan lalu')),
        DropdownMenuItem(value: 'custom', child: Text('Rentang tanggal')),
      ],
      onChanged: (value) async {
        if (value == null) return;
        final now = DateTime.now();
        DateTime start, end;
        if (value == 'custom') {
          final range = await showDateRangePicker(
            context: context,
            firstDate: DateTime(2020),
            lastDate: DateTime(2100),
            initialDateRange: _dateRange,
          );
          if (range == null) return;
          start = range.start;
          end = range.end;
        } else {
          final today = DateTime(now.year, now.month, now.day);
          switch (value) {
            case 'yesterday':
              start = end = today.subtract(const Duration(days: 1));
            case 'week':
              start = today.subtract(Duration(days: today.weekday - 1));
              end = today;
            case 'last7':
              start = today.subtract(const Duration(days: 6));
              end = today;
            case 'month':
              start = DateTime(today.year, today.month);
              end = today;
            case 'lastMonth':
              start = DateTime(today.year, today.month - 1);
              end = DateTime(today.year, today.month, 0);
            default:
              start = end = today;
          }
        }
        if (!mounted) return;
        setState(
          () => filter = filter.copyWith(
            page: 1,
            dateFrom: _date(start),
            dateTo: _date(end),
          ),
        );
      },
    ),
  );

  DateTimeRange? get _dateRange {
    final start = filter.dateFrom;
    final end = filter.dateTo;
    if (start == null || end == null) return null;
    final from = DateTime.tryParse(start);
    final to = DateTime.tryParse(end);
    return from == null || to == null
        ? null
        : DateTimeRange(start: from, end: to);
  }

  String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  Widget _searchInput() => SizedBox(
    width: 155,
    child: TextField(
      decoration: const InputDecoration(
        labelText: 'Cari kode',
        prefixIcon: Icon(Icons.search),
        isDense: true,
      ),
      onChanged: (value) {
        _searchDebounce?.cancel();
        _searchDebounce = Timer(const Duration(milliseconds: 350), () {
          if (!mounted) return;
          _update(search: value, clearSearch: value.trim().isEmpty);
        });
      },
    ),
  );
  Widget _supplierFilter(AsyncValue<PageResult<SupplierModel>> state) =>
      state.when(
        loading: () => const LinearProgressIndicator(),
        error: (_, _) => const Text('Supplier tidak tersedia'),
        data: (result) => DropdownButtonFormField<int?>(
          isExpanded: true,
          initialValue: filter.supplierId,
          decoration: const InputDecoration(labelText: 'Supplier'),
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Semua')),
            ...result.items.map(
              (s) => DropdownMenuItem<int?>(value: s.id, child: Text(s.name)),
            ),
          ],
          onChanged: (v) => _update(supplierId: v),
        ),
      );
  Widget _statusFilter(
    String label,
    String? value,
    Map<String, String> items,
    ValueChanged<String?> changed,
  ) => SizedBox(
    width: 170,
    child: DropdownButtonFormField<String?>(
      isExpanded: true,
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('Semua')),
        ...items.entries.map(
          (e) => DropdownMenuItem<String?>(value: e.key, child: Text(e.value)),
        ),
      ],
      onChanged: changed,
    ),
  );
  Widget _data(PageResult<PurchasingReportModel> result) {
    if (result.items.isEmpty) {
      return Center(
        child: Text(
          (filter.search ?? '').trim().isEmpty
              ? 'Belum ada laporan pembelian stok.'
              : 'Laporan pembelian stok tidak ditemukan.',
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: AppDataTable<PurchasingReportModel>(
            items: result.items,
            columns: [
              AppTableColumn(
                label: 'Kode',
                width: 190,
                cell: (i, _) => Text(i.code),
              ),
              AppTableColumn(
                label: 'Tanggal',
                width: 205,
                cell: (i, _) => Text(formatApiDateTime(i.purchaseDate)),
              ),
              AppTableColumn(
                label: 'Supplier',
                width: 180,
                cell: (i, _) => Text(i.supplier?.name ?? '—'),
              ),
              AppTableColumn(
                label: 'Permintaan',
                width: 180,
                cell: (i, _) => Text(i.request?.code ?? '—'),
              ),
              AppTableColumn(
                label: 'Total',
                width: 140,
                numeric: true,
                cell: (i, _) => Text(
                  formatRupiahValue(i.total),
                  textAlign: TextAlign.right,
                ),
              ),
              AppTableColumn(
                label: 'Pembayaran',
                width: 140,
                cell: (i, _) => PurchaseStatusBadge(i.paymentStatus),
              ),
              AppTableColumn(
                label: 'Penerimaan',
                width: 170,
                cell: (i, _) => PurchaseStatusBadge(i.receiptStatus),
              ),
              AppTableColumn(
                label: 'Aksi',
                width: 80,
                cell: (i, _) => IconButton(
                  onPressed: () => context.go('/reports/purchases/${i.id}'),
                  icon: const Icon(Icons.visibility_outlined),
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
              : 'Gagal memuat laporan pembelian stok.',
        ),
        FilledButton(onPressed: retry, child: const Text('Coba lagi')),
      ],
    ),
  );
}

class _ExportButton extends StatefulWidget {
  const _ExportButton({required this.page, required this.format});
  final _PurchasingReportsPageState page;
  final String format;

  @override
  State<_ExportButton> createState() => _ExportButtonState();
}

class _ExportButtonState extends State<_ExportButton> {
  bool busy = false;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: busy ? null : _export,
    icon: busy
        ? const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(
            widget.format == 'pdf' ? Icons.picture_as_pdf : Icons.table_view,
          ),
    label: Text('Export ${widget.format.toUpperCase()}'),
  );

  Future<void> _export() async {
    setState(() => busy = true);
    try {
      final binary = await widget.page.ref
          .read(purchasingReportRepositoryProvider)
          .export(
            format: widget.format,
            dateFrom: widget.page.filter.dateFrom,
            dateTo: widget.page.filter.dateTo,
            search: widget.page.filter.search,
            receiptStatus: widget.page.filter.receiptStatus,
            paymentStatus: widget.page.filter.paymentStatus,
            purchaseStatus: widget.page.filter.purchaseStatus,
            supplierId: widget.page.filter.supplierId,
          );
      final filename = documentFilename(
        binary,
        'laporan-pembelian-stok.${widget.format}',
      );
      await FilePicker.saveFile(
        fileName: filename,
        bytes: binary.bytes,
        mimeType: binary.contentType ?? 'application/octet-stream',
        dialogTitle: 'Simpan laporan pembelian stok',
      );
    } catch (error) {
      if (mounted) {
        await AppFeedback.showException(
          context,
          title: 'Export Gagal',
          error: error,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
