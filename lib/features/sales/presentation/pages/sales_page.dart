import 'dart:async';
import 'dart:io';

import 'package:pdfrx/pdfrx.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/shared/utils/ui_copy.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/presentation/selection/selection_providers.dart';
import 'package:powergym_desktop/shared/selection/selection_dialog.dart';
import 'package:powergym_desktop/features/sales/data/models/sales_models.dart';
import 'package:powergym_desktop/features/sales/presentation/providers/sales_providers.dart';
import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/shared/receipts/transaction_print_service.dart';
import 'package:powergym_desktop/shared/receipts/transaction_receipt_document.dart';
import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';
import 'package:powergym_desktop/shared/receipts/receipt_esc_pos_renderer.dart';

class SalesPage extends ConsumerStatefulWidget {
  const SalesPage({super.key});

  @override
  ConsumerState<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends ConsumerState<SalesPage> {
  int page = 1;
  String? status, method;
  String search = '';
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  SalesListFilter get filter => SalesListFilter(
    page: page,
    status: status,
    method: method,
    search: search.isEmpty ? null : search,
  );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(salesListProvider(filter));
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Kelola transaksi penjualan produk kasir.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TransactionToolbar(
            leading: IconButton(
              tooltip: 'Refresh',
              onPressed: state.isLoading
                  ? null
                  : () => ref.invalidate(salesListProvider(filter)),
              icon: const Icon(Icons.refresh),
            ),
            filters: [
              SizedBox(
                width: 170,
                child: _filter(
                  'Status',
                  status,
                  const {
                    'pending': 'Pending',
                    'berhasil': 'Berhasil',
                    'dibatalkan': 'Dibatalkan',
                  },
                  (value) => setState(() {
                    status = value;
                    page = 1;
                  }),
                ),
              ),
              SizedBox(
                width: 150,
                child: _filter(
                  'Metode',
                  method,
                  const {'tunai': 'Tunai', 'qris': 'QRIS'},
                  (value) => setState(() {
                    method = value;
                    page = 1;
                  }),
                ),
              ),
            ],
            center: FilledButton.icon(
              onPressed: () => _createSale(context),
              icon: const Icon(Icons.add),
              label: const Text('Transaksi Baru'),
            ),
            search: TextField(
              decoration: const InputDecoration(
                labelText: 'Cari penjualan',
                hintText: 'Kode penjualan',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _ErrorState(
                error: error,
                retry: () => ref.invalidate(salesListProvider(filter)),
              ),
              data: (result) => _table(context, result),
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
        search = value.trim();
        page = 1;
      });
    });
  }

  Widget _filter(
    String label,
    String? value,
    Map<String, String> items,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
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

  Widget _table(BuildContext context, PageResult<SaleModel> result) {
    if (result.items.isEmpty) {
      final hasCriteria = search.isNotEmpty || status != null || method != null;
      return Center(
        child: Text(
          UiCopy.emptyList(
            entity: 'Transaksi penjualan',
            hasCriteria: hasCriteria,
            initialMessage: 'Belum ada transaksi penjualan.',
          ),
          textAlign: TextAlign.center,
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: AppDataTable<SaleModel>(
            items: result.items,
            columns: [
              AppTableColumn(
                label: 'Kode penjualan',
                width: 190,
                cell: (item, _) => Text(
                  item.code,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              AppTableColumn(
                label: 'Tanggal',
                width: 210,
                cell: (item, _) => Text(formatApiDateTime(item.saleDate)),
              ),
              AppTableColumn(
                label: 'Total',
                width: 150,
                numeric: true,
                cell: (item, _) => Text(
                  formatRupiahValue(item.total),
                  textAlign: TextAlign.right,
                ),
              ),
              AppTableColumn(
                label: 'Metode',
                width: 100,
                cell: (item, _) =>
                    Text(item.method == 'qris' ? 'QRIS' : 'Tunai'),
              ),
              AppTableColumn(
                label: 'Status',
                width: 125,
                cell: (item, _) => AppStatusBadge(
                  item.status,
                  variant: AppStatusBadgeVariant.payment,
                ),
              ),
              AppTableColumn(
                label: 'Bukti',
                width: 100,
                cell: (item, _) => Text(item.proofAvailable ? 'Tersedia' : '—'),
              ),
              AppTableColumn(
                label: 'Aksi',
                width: 220,
                cell: (item, _) => Wrap(
                  spacing: 2,
                  children: [
                    if (item.proofAvailable)
                      IconButton(
                        tooltip: 'Lihat bukti pembayaran',
                        icon: const Icon(Icons.image_outlined),
                        onPressed: () => _showProof(context, item),
                      ),
                    if (item.status == 'berhasil')
                      IconButton(
                        tooltip: 'Cetak struk',
                        icon: const Icon(Icons.print_outlined),
                        onPressed: () => _printSale(context, item),
                      ),
                    IconButton(
                      tooltip: 'Detail',
                      icon: const Icon(Icons.visibility_outlined),
                      onPressed: () => _showDetail(context, item.id),
                    ),
                  ],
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
    );
  }

  Future<void> _createSale(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => const _CreateSaleDialog(),
    );
    if (context.mounted) ref.invalidate(salesListProvider(filter));
  }

  Future<void> _showDetail(BuildContext context, int id) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _SaleDetailDialog(id: id),
    );
    if (context.mounted) ref.invalidate(salesListProvider(filter));
  }

  Future<void> _showProof(BuildContext context, SaleModel item) async {
    try {
      final proof = await ref
          .read(salesRepositoryProvider)
          .paymentProof(item.id);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => _BinaryPreviewDialog(
          document: proof,
          title: 'Bukti pembayaran ${item.code}',
        ),
      );
    } catch (error) {
      if (context.mounted) {
        await AppFeedback.showException(
          context,
          title: 'Bukti Pembayaran Gagal Dibuka',
          error: error,
        );
      }
    }
  }

  Future<void> _printSale(BuildContext context, SaleModel item) async {
    try {
      final sale = await ref.read(salesRepositoryProvider).sale(item.id);
      final receiptData = receiptDataFromSale(sale);
      final result = await TransactionPrintService.printEscPosReceipt(
        ReceiptEscPosRenderer.render(receiptData),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message ?? result.status.name)),
        );
      }
    } catch (error) {
      if (context.mounted) {
        await AppFeedback.showException(
          context,
          title: 'Cetak Struk Gagal',
          error: error,
        );
      }
    }
  }
}

class _CreateSaleDialog extends ConsumerStatefulWidget {
  const _CreateSaleDialog();
  @override
  ConsumerState<_CreateSaleDialog> createState() => _CreateSaleDialogState();
}

class _CreateSaleDialogState extends ConsumerState<_CreateSaleDialog> {
  final items = <int, _CartItem>{};
  String method = 'tunai';
  SaleModel? sale;
  bool busy = false;
  Object? error;

  @override
  Widget build(BuildContext context) {
    final total = items.values.fold<double>(0, (sum, item) => sum + item.total);
    return AlertDialog(
      title: Text(sale == null ? 'Transaksi Penjualan Baru' : sale!.code),
      content: SizedBox(
        width: 760,
        child: sale == null ? _cart(context, total) : _lifecycle(context),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
        if (sale == null)
          FilledButton(
            onPressed: busy || items.isEmpty ? null : _create,
            child: busy ? const _Busy() : const Text('Buat Pending'),
          ),
      ],
    );
  }

  Widget _cart(BuildContext context, double total) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OutlinedButton.icon(
        onPressed: busy ? null : _pickProduct,
        icon: const Icon(Icons.add_shopping_cart_outlined),
        label: const Text('Pilih Produk'),
      ),
      const SizedBox(height: 12),
      if (items.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('Belum ada produk dipilih.')),
        ),
      if (items.isNotEmpty)
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320),
          child: ListView(
            shrinkWrap: true,
            children: items.values.map((item) => _cartRow(item)).toList(),
          ),
        ),
      const Divider(),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Total'),
          Text(
            formatRupiahValue(total.toStringAsFixed(2)),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: method,
        decoration: const InputDecoration(labelText: 'Metode pembayaran'),
        items: const [
          DropdownMenuItem(value: 'tunai', child: Text('Tunai')),
          DropdownMenuItem(value: 'qris', child: Text('QRIS')),
        ],
        onChanged: busy ? null : (value) => setState(() => method = value!),
      ),
      if (error != null) _errorText(error!),
    ],
  );

  Widget _cartRow(_CartItem item) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text('${item.product.code} — ${item.product.name}'),
    subtitle: Text(
      '${formatRupiahValue(item.product.price)} × ${item.quantity} = ${formatRupiahValue(item.total.toStringAsFixed(2))}',
    ),
    trailing: SizedBox(
      width: 150,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          IconButton(
            onPressed: busy || item.quantity <= 1
                ? null
                : () => setState(() => item.quantity--),
            icon: const Icon(Icons.remove),
          ),
          Text('${item.quantity}'),
          IconButton(
            onPressed: busy ? null : () => setState(() => item.quantity++),
            icon: const Icon(Icons.add),
          ),
          IconButton(
            onPressed: busy
                ? null
                : () => setState(() => items.remove(item.product.id)),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    ),
  );

  Widget _lifecycle(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _line('Status', UiCopy.statusLabel(sale!.status)),
      _line('Total', formatRupiahValue(sale!.total)),
      _line('Metode', sale!.method == 'qris' ? 'QRIS' : 'Tunai'),
      if (sale!.method == 'qris')
        _line(
          'Bukti pembayaran',
          sale!.proofAvailable ? 'Tersedia' : 'Belum tersedia',
        ),
      if (error != null) _errorText(error!),
      const SizedBox(height: 16),
      if (sale!.status == 'pending') ...[
        if (sale!.method == 'qris')
          OutlinedButton.icon(
            onPressed: busy ? null : _uploadProof,
            icon: const Icon(Icons.upload_file_outlined),
            label: Text(sale!.proofAvailable ? 'Ganti bukti' : 'Upload bukti'),
          ),
        if (sale!.method == 'tunai' || sale!.proofAvailable)
          FilledButton(
            onPressed: busy ? null : _confirm,
            child: busy
                ? const _Busy()
                : Text(
                    sale!.method == 'tunai'
                        ? 'Konfirmasi tunai'
                        : 'Konfirmasi QRIS',
                  ),
          ),
        TextButton(
          onPressed: busy ? null : _cancel,
          child: const Text('Batalkan'),
        ),
      ],
    ],
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        SizedBox(width: 180, child: Text(label)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Widget _errorText(Object value) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      describeException(value),
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );

  Future<void> _pickProduct() async {
    final source = ref.read(cashierProductSelectionDataSourceProvider);
    final product = await showSelectionDialog<ProductModel>(
      context: context,
      source: source,
    );
    if (!mounted || product == null) return;
    setState(() {
      final current = items[product.id];
      if (current == null) {
        items[product.id] = _CartItem(product);
      } else {
        current.quantity++;
      }
    });
  }

  Future<void> _create() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final created = await ref
          .read(salesMutationProvider.notifier)
          .create(
            method: method,
            details: items.values
                .map(
                  (item) => {
                    'id_produk': item.product.id,
                    'jumlah': item.quantity,
                  },
                )
                .toList(),
          );
      if (mounted) setState(() => sale = created);
    } catch (value) {
      if (mounted) setState(() => error = value);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _uploadProof() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
    );
    final path = result.isEmpty ? null : result.first.path;
    if (path == null) return;
    if (await File(path).length() > 5 * 1024 * 1024) {
      if (mounted) {
        setState(
          () => error = const ApiException('Ukuran bukti maksimal 5 MB.'),
        );
      }
      return;
    }
    await _run(
      () async => sale = await ref
          .read(salesMutationProvider.notifier)
          .uploadProof(sale!.id, filePath: path),
    );
  }

  Future<void> _confirm() async => _run(
    () async =>
        sale = await ref.read(salesMutationProvider.notifier).confirm(sale!.id),
    errorTitle: 'Konfirmasi Penjualan Gagal',
    stockConflictTitle: true,
  );
  Future<void> _cancel() async => _run(
    () async =>
        sale = await ref.read(salesMutationProvider.notifier).cancel(sale!.id),
  );

  Future<void> _run(
    Future<void> Function() action, {
    String errorTitle = 'Operasi Penjualan Gagal',
    bool stockConflictTitle = false,
  }) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (value) {
      if (mounted) {
        setState(() => error = value);
        final title =
            stockConflictTitle &&
                value is AppException &&
                value.statusCode == 409
            ? 'Stok Tidak Mencukupi'
            : errorTitle;
        await AppFeedback.showException(context, title: title, error: value);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class _SaleDetailDialog extends ConsumerStatefulWidget {
  const _SaleDetailDialog({required this.id});
  final int id;
  @override
  ConsumerState<_SaleDetailDialog> createState() => _SaleDetailDialogState();
}

class _SaleDetailDialogState extends ConsumerState<_SaleDetailDialog> {
  SaleModel? sale;
  Object? error;
  bool loading = true, busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await ref.read(salesRepositoryProvider).sale(widget.id);
      if (mounted) {
        setState(() {
          sale = result;
          loading = false;
        });
      }
    } catch (value) {
      if (mounted) {
        setState(() {
          error = value;
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(sale?.code ?? 'Detail penjualan'),
    content: SizedBox(
      width: 700,
      child: loading
          ? const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            )
          : error != null
          ? _ErrorState(error: error!, retry: _load)
          : _content(),
    ),
    actions: [
      if (sale != null)
        OutlinedButton.icon(
          onPressed: busy ? null : _showReceipt,
          icon: const Icon(Icons.receipt_long_outlined),
          label: const Text('Lihat Nota'),
        ),
      if (sale?.proofAvailable == true)
        OutlinedButton.icon(
          onPressed: busy ? null : _showProof,
          icon: const Icon(Icons.image_outlined),
          label: const Text('Lihat Bukti Pembayaran'),
        ),
      if (sale?.status == 'pending' && sale?.method == 'qris')
        OutlinedButton.icon(
          onPressed: busy ? null : _uploadProof,
          icon: const Icon(Icons.upload_file_outlined),
          label: Text(sale!.proofAvailable ? 'Ganti bukti' : 'Upload bukti'),
        ),
      if (sale?.status == 'pending' &&
          (sale?.method == 'tunai' || sale?.proofAvailable == true))
        FilledButton(
          onPressed: busy ? null : _confirm,
          child: const Text('Konfirmasi'),
        ),
      if (sale?.status == 'pending')
        TextButton(
          onPressed: busy ? null : _cancel,
          child: const Text('Batalkan'),
        ),
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  );

  Widget _content() => ListView(
    shrinkWrap: true,
    children: [
      if (error != null) _errorText(error!),
      _line('Tanggal', formatApiDateTime(sale!.saleDate)),
      _line('Kasir', sale!.user?['nama_lengkap']?.toString() ?? '—'),
      _line('Metode', sale!.method == 'qris' ? 'QRIS' : 'Tunai'),
      _line('Status', UiCopy.statusLabel(sale!.status)),
      _line(
        'Bukti pembayaran',
        sale!.proofAvailable ? 'Tersedia' : 'Belum tersedia',
      ),
      const Divider(),
      ...sale!.details.map(
        (detail) => ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(detail.product?.name ?? 'Produk #${detail.productId}'),
          subtitle: Text(
            '${detail.quantity} × ${formatRupiahValue(detail.unitPrice)}',
          ),
          trailing: Text(formatRupiahValue(detail.subtotal)),
        ),
      ),
      const Divider(),
      _line('Total', formatRupiahValue(sale!.total)),
      _line('Waktu berhasil', formatApiDateTime(sale!.successfulAt)),
    ],
  );

  Future<void> _showReceipt() async {
    final receiptData = receiptDataFromSale(sale!);
    final document = await TransactionReceiptDocument.fromReceiptData(
      receiptData,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _ReceiptDialog(
        document: document,
        receiptData: receiptData,
        title: 'Nota ${sale!.code}',
        filename: 'sale-${sale!.id}',
      ),
    );
  }

  Future<void> _showProof() async {
    final proof = await ref
        .read(salesRepositoryProvider)
        .paymentProof(sale!.id);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _BinaryPreviewDialog(
        document: proof,
        title: 'Bukti pembayaran ${sale!.code}',
      ),
    );
  }

  Widget _errorText(Object value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      describeException(value),
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 180, child: Text(label)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Future<void> _uploadProof() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
    );
    final path = result.isEmpty ? null : result.first.path;
    if (path == null) return;
    if (await File(path).length() > 5 * 1024 * 1024) {
      if (mounted) {
        setState(
          () => error = const ApiException('Ukuran bukti maksimal 5 MB.'),
        );
      }
      return;
    }
    await _run(
      () async => sale = await ref
          .read(salesMutationProvider.notifier)
          .uploadProof(widget.id, filePath: path),
    );
  }

  Future<void> _confirm() async => _run(
    () async => sale = await ref
        .read(salesMutationProvider.notifier)
        .confirm(widget.id),
    errorTitle: 'Konfirmasi Penjualan Gagal',
    stockConflictTitle: true,
  );
  Future<void> _cancel() async => _run(
    () async =>
        sale = await ref.read(salesMutationProvider.notifier).cancel(widget.id),
  );

  Future<void> _run(
    Future<void> Function() action, {
    String errorTitle = 'Operasi Penjualan Gagal',
    bool stockConflictTitle = false,
  }) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (value) {
      if (mounted) {
        setState(() => error = value);
        final title =
            stockConflictTitle &&
                value is AppException &&
                value.statusCode == 409
            ? 'Stok Tidak Mencukupi'
            : errorTitle;
        await AppFeedback.showException(context, title: title, error: value);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class _ReceiptDialog extends StatelessWidget {
  const _ReceiptDialog({
    required this.document,
    required this.receiptData,
    required this.title,
    required this.filename,
  });
  final TransactionReceiptDocument document;
  final ReceiptData receiptData;
  final String title, filename;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(title),
    content: SizedBox(
      width: 320,
      height: 520,
      child: PdfViewer.data(document.pdfBytes, sourceName: filename),
    ),
    actions: [
      FilledButton.icon(
        onPressed: () async {
          final result = await TransactionPrintService.printEscPosReceipt(
            ReceiptEscPosRenderer.render(receiptData),
          );
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(result.message ?? result.status.name)),
            );
          }
        },
        icon: const Icon(Icons.print_outlined),
        label: const Text('Cetak'),
      ),
      OutlinedButton.icon(
        onPressed: () async {
          try {
            final saved = await FilePicker.saveFile(
              fileName: 'Nota-${receiptData.transactionCode}.pdf',
              bytes: document.pdfBytes,
              mimeType: 'application/pdf',
              dialogTitle: 'Simpan nota Sales sebagai PDF',
            );
            if (!context.mounted || saved == null) return;
            await AppFeedback.showSuccess(
              context,
              title: 'Nota Tersimpan',
              message: 'Nota Sales berhasil disimpan sebagai PDF.',
            );
          } catch (error) {
            if (context.mounted) {
              await AppFeedback.showException(
                context,
                title: 'Unduh Nota Gagal',
                error: error,
              );
            }
          }
        },
        icon: const Icon(Icons.download_outlined),
        label: const Text('Unduh PDF'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  );
}

class _BinaryPreviewDialog extends StatelessWidget {
  const _BinaryPreviewDialog({required this.document, required this.title});
  final BinaryResponse document;
  final String title;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(title),
    content: SizedBox(
      width: 520,
      height: 560,
      child: document.contentType?.startsWith('image/') == true
          ? InteractiveViewer(
              child: Image.memory(document.bytes, fit: BoxFit.contain),
            )
          : const Center(child: Text('Format bukti tidak dapat dipreview.')),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  );
}

class _CartItem {
  _CartItem(this.product);
  final ProductModel product;
  int quantity = 1;
  double get total => (double.tryParse(product.price) ?? 0) * quantity;
}

class _Busy extends StatelessWidget {
  const _Busy();
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 18,
    height: 18,
    child: CircularProgressIndicator(strokeWidth: 2),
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
        Text(describeException(error)),
        const SizedBox(height: 12),
        FilledButton(onPressed: retry, child: const Text('Coba lagi')),
      ],
    ),
  );
}
