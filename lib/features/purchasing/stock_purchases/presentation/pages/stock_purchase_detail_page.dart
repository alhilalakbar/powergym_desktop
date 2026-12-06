import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';

import 'dart:developer' as developer;

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/core/theme/app_colors.dart';

import 'dart:math';

import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';
import 'package:powergym_desktop/shared/selection/selection_field.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/presentation/selection/selection_providers.dart';
import 'package:powergym_desktop/features/purchasing/requests/presentation/providers/purchase_request_providers.dart';
import 'package:powergym_desktop/features/purchasing/stock_purchases/data/models/stock_purchase_models.dart';
import 'package:powergym_desktop/features/purchasing/requests/data/models/purchase_request_models.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/features/authentication/domain/auth_user.dart';
import 'package:powergym_desktop/features/purchasing/shared/presentation/widgets/purchase_status_badge.dart';
import 'package:powergym_desktop/features/purchasing/stock_purchases/presentation/providers/stock_purchase_providers.dart';
import 'package:powergym_desktop/features/purchasing/requests/presentation/dialogs/purchase_document_preview_dialog.dart';

class StockPurchaseDetailPage extends ConsumerWidget {
  const StockPurchaseDetailPage({required this.purchaseId, super.key});
  final int purchaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(stockPurchaseDetailProvider(purchaseId));
    return Padding(
      padding: const EdgeInsets.all(24),
      child: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorState(
          error: error,
          onRetry: () =>
              ref.invalidate(stockPurchaseDetailProvider(purchaseId)),
        ),
        data: (purchase) => _PurchaseDetailContent(
          purchase: purchase,
          isAdmin: _isAdmin(ref.read(authControllerProvider).user),
        ),
      ),
    );
  }
}

bool _isAdmin(AuthUser? user) => user?.roleName.trim().toLowerCase() == 'admin';

class _PurchaseDetailContent extends ConsumerWidget {
  const _PurchaseDetailContent({required this.purchase, required this.isAdmin});
  final StockPurchaseModel purchase;
  final bool isAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchaseStatus = purchase.purchaseStatus.trim().toLowerCase();
    final receiptStatus = purchase.receiptStatus.trim().toLowerCase();
    final hasReceivingRemainder = purchase.details.any(
      (detail) => detail.quantity > detail.receivedQuantity,
    );
    developer.log(
      'purchase_detail_actions: role=${isAdmin ? 'Admin' : 'non-Admin'}, '
      'purchaseStatus=${purchase.purchaseStatus}, receiptStatus=${purchase.receiptStatus}, '
      'hasReceivingRemainder=$hasReceivingRemainder',
      name: 'power_gym.purchase',
    );
    return ListView(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              SizedBox(
                width: 260,
                child: Text(
                  'Detail Pembelian Stok',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              Text(
                purchase.code,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (purchaseStatus != 'dibatalkan' &&
                  (purchaseStatus == 'draft' ||
                      (purchaseStatus == 'dipesan' &&
                          purchase.paymentStatus.trim().toLowerCase() ==
                              'belum_lunas' &&
                          purchase.receipts.isEmpty))) ...[
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => PurchaseCancelDialog(purchase: purchase),
                  ),
                  child: const Text('Batalkan'),
                ),
              ],
              if (isAdmin &&
                  purchaseStatus == 'dipesan' &&
                  receiptStatus != 'selesai_diterima' &&
                  hasReceivingRemainder) ...[
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => ReceiptDialog(purchase: purchase),
                  ),
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: const Text('Catat Penerimaan'),
                ),
              ],
              if (isAdmin && purchaseStatus == 'draft') ...[
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => ConfirmPurchaseDialog(purchase: purchase),
                  ),
                  icon: const Icon(Icons.check),
                  label: const Text('Konfirmasi Pesanan'),
                ),
              ],
              if (isAdmin &&
                  purchaseStatus == 'dipesan' &&
                  purchase.paymentStatus.trim().toLowerCase() ==
                      'belum_lunas') ...[
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => PayPurchaseDialog(purchase: purchase),
                  ),
                  child: const Text('Bayar / Lunasi'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SummaryCard(purchase: purchase),
        _DocumentCard(purchase: purchase, ref: ref),
        const SizedBox(height: 16),
        _SectionCard(
          title: 'Rincian Produk',
          child: _ProductTable(details: purchase.details),
        ),
        const SizedBox(height: 16),
        _ReceiptHistorySection(receipts: purchase.receipts),
      ],
    );
  }
}

class _ReceiptHistorySection extends StatelessWidget {
  const _ReceiptHistorySection({required this.receipts});
  final List<ReceiptModel> receipts;

  @override
  Widget build(BuildContext context) => _SectionCard(
    title: 'Riwayat Penerimaan',
    child: receipts.isEmpty
        ? const Text('Belum ada penerimaan barang.')
        : SizedBox(
            height: 160,
            child: AppDataTable<ReceiptModel>(
              items: receipts,
              columns: [
                AppTableColumn(
                  label: 'Kode penerimaan',
                  width: 190,
                  cell: (item, _) => Text(item.code),
                ),
                AppTableColumn(
                  label: 'Tanggal',
                  width: 190,
                  cell: (item, _) => Text(formatApiDateTime(item.date)),
                ),
                AppTableColumn(
                  label: 'Total kuantitas',
                  width: 150,
                  numeric: true,
                  cell: (item, _) => Text(
                    '${item.details.fold<int>(0, (sum, detail) => sum + detail.quantity)} unit',
                  ),
                ),
                AppTableColumn(
                  label: 'Aksi',
                  width: 90,
                  cell: (item, _) => IconButton(
                    tooltip: 'Detail penerimaan',
                    icon: const Icon(Icons.visibility_outlined),
                    onPressed: () => _showReceiptDetail(context, item),
                  ),
                ),
              ],
            ),
          ),
  );

  void _showReceiptDetail(BuildContext context, ReceiptModel receipt) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Detail ${receipt.code}'),
        content: SizedBox(
          width: 620,
          child: ListView(
            shrinkWrap: true,
            children: [
              Text('Tanggal: ${formatApiDateTime(receipt.date)}'),
              Text('Catatan: ${receipt.note ?? '—'}'),
              const Divider(),
              ...receipt.details.map(
                (detail) => ListTile(
                  title: Text('Detail produk #${detail.purchaseDetailId}'),
                  subtitle: Text('Diterima: ${detail.quantity} unit'),
                  trailing: Text(
                    'Sisa batch: ${detail.remainingQuantity} unit',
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

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({required this.purchase, required this.ref});
  final StockPurchaseModel purchase;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) => _SectionCard(
    title: 'Dokumen',
    child: Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        _DocumentButton(
          purchase: purchase,
          type: 'bukti_pembayaran',
          label: 'Bukti pembayaran',
          available: purchase.paymentProofAvailable,
          ref: ref,
        ),
        _DocumentButton(
          purchase: purchase,
          type: 'bukti_nota',
          label: 'Nota supplier',
          available: purchase.supplierNoteAvailable,
          ref: ref,
        ),
      ],
    ),
  );
}

class _DocumentButton extends StatelessWidget {
  const _DocumentButton({
    required this.purchase,
    required this.type,
    required this.label,
    required this.available,
    required this.ref,
  });
  final StockPurchaseModel purchase;
  final String type, label;
  final bool available;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    if (!available) {
      return OutlinedButton.icon(
        icon: const Icon(Icons.upload_file_outlined),
        label: Text('Upload $label'),
        onPressed: () => _upload(context),
      );
    }
    return Wrap(
      spacing: 8,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.visibility_outlined),
          label: const Text('Preview'),
          onPressed: () => _preview(context),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.download_outlined),
          label: const Text('Download'),
          onPressed: () => _download(context),
        ),
        PopupMenuButton<String>(
          tooltip: 'Aksi dokumen',
          onSelected: (_) => _upload(context),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'replace', child: Text('Ganti dokumen')),
          ],
          child: const Icon(Icons.more_horiz),
        ),
      ],
    );
  }

  Future<void> _upload(BuildContext context) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
    );
    final path = result.isEmpty ? null : result.first.path;
    if (path == null || !context.mounted) return;
    try {
      await ref
          .read(stockPurchaseMutationProvider.notifier)
          .uploadDocument(purchase.id, type: type, filePath: path);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$label berhasil diunggah.')));
      }
    } catch (error) {
      if (context.mounted) {
        await AppFeedback.showException(
          context,
          title: 'Gagal Mengunggah Dokumen',
          error: error,
        );
      }
    }
  }

  Future<void> _preview(BuildContext context) async {
    await _withDocument(context, (document) async {
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => PurchaseDocumentPreviewDialog(
          document: document,
          title: label,
          sourceName: 'purchase-document/${purchase.id}/$type',
        ),
      );
    });
  }

  Future<void> _download(BuildContext context) async {
    await _withDocument(context, (document) async {
      final filename = documentFilename(
        document,
        documentFallbackFilename(type, document.contentType),
      );
      final uri = await FilePicker.saveFile(
        fileName: filename,
        bytes: document.bytes,
        mimeType: document.contentType ?? 'application/octet-stream',
        dialogTitle: 'Simpan $label',
      );
      if (context.mounted && uri != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dokumen berhasil disimpan.')),
        );
      }
    });
  }

  Future<void> _withDocument(
    BuildContext context,
    Future<void> Function(BinaryResponse document) action,
  ) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final document = await ref
          .read(stockPurchaseRepositoryProvider)
          .downloadDocument(purchase.id, type: type);
      if (document.bytes.isEmpty) {
        throw const ApiException('Dokumen kosong.');
      }
      if (isPdfDocument(document) && !hasPdfSignature(document)) {
        throw const ApiException('Response bukan PDF yang valid.');
      }
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      await action(document);
    } catch (error) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        await AppFeedback.showException(
          context,
          title: 'Gagal Memuat Dokumen',
          error: error,
        );
      }
    }
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.purchase});
  final StockPurchaseModel purchase;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Wrap(
        spacing: 40,
        runSpacing: 18,
        children: [
          _InfoGroup(
            title: 'Informasi Pembelian',
            values: [
              _InfoLine('Tanggal', formatApiDateTime(purchase.purchaseDate)),
              _InfoLine(
                'Metode pembayaran',
                purchase.paymentMethod.toUpperCase(),
              ),
              _InfoLine('Total', formatRupiahValue(purchase.total)),
              _InfoLine(
                'Status pembelian',
                null,
                badge: PurchaseStatusBadge(purchase.purchaseStatus),
              ),
              _InfoLine(
                'Status pembayaran',
                null,
                badge: PurchaseStatusBadge(purchase.paymentStatus),
              ),
              _InfoLine(
                'Status penerimaan',
                null,
                badge: PurchaseStatusBadge(purchase.receiptStatus),
              ),
            ],
          ),
          _InfoGroup(
            title: 'Informasi Supplier',
            values: [
              _InfoLine('Kode supplier', purchase.supplier?.code ?? '—'),
              _InfoLine('Nama supplier', purchase.supplier?.name ?? '—'),
            ],
          ),
          _InfoGroup(
            title: 'Referensi Permintaan Pembelian',
            values: [
              _InfoLine('Kode permintaan', purchase.request?.code ?? '—'),
              _InfoLine('Status permintaan', purchase.request?.status ?? '—'),
            ],
          ),
        ],
      ),
    ),
  );
}

class _InfoGroup extends StatelessWidget {
  const _InfoGroup({required this.title, required this.values});
  final String title;
  final List<_InfoLine> values;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 310,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        ...values,
      ],
    ),
  );
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.label, this.value, {this.badge});
  final String label;
  final String? value;
  final Widget? badge;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 135,
          child: Text(label, style: TextStyle(color: AppColors.textSecondary)),
        ),
        Expanded(child: badge ?? Text(value ?? '—')),
      ],
    ),
  );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    ),
  );
}

class _ProductTable extends StatelessWidget {
  const _ProductTable({required this.details});
  final List<StockPurchaseDetailModel> details;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 220,
    child: AppDataTable<StockPurchaseDetailModel>(
      items: details,
      columns: [
        AppTableColumn(
          label: 'Produk',
          width: 220,
          cell: (item, _) =>
              Text(item.product?.name ?? 'Produk #${item.productId}'),
        ),
        AppTableColumn(
          label: 'Kode',
          width: 130,
          cell: (item, _) => Text(item.product?.code ?? '—'),
        ),
        AppTableColumn(
          label: 'Dipesan',
          width: 90,
          numeric: true,
          cell: (item, _) =>
              Text('${item.quantity}', textAlign: TextAlign.right),
        ),
        AppTableColumn(
          label: 'Harga satuan',
          width: 140,
          numeric: true,
          cell: (item, _) => Text(
            formatRupiahValue(item.unitPrice),
            textAlign: TextAlign.right,
          ),
        ),
        AppTableColumn(
          label: 'Subtotal',
          width: 140,
          numeric: true,
          cell: (item, _) => Text(
            formatRupiahValue(item.subtotal),
            textAlign: TextAlign.right,
          ),
        ),
        AppTableColumn(
          label: 'Diterima',
          width: 90,
          numeric: true,
          cell: (item, _) =>
              Text('${item.receivedQuantity}', textAlign: TextAlign.right),
        ),
        AppTableColumn(
          label: 'Sisa',
          width: 90,
          numeric: true,
          cell: (item, _) => Text(
            '${item.quantity - item.receivedQuantity}',
            textAlign: TextAlign.right,
          ),
        ),
      ],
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
              ? (error as AppException).message
              : 'Gagal memuat detail pembelian.',
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
      ],
    ),
  );
}

class ReceiptDialog extends ConsumerStatefulWidget {
  const ReceiptDialog({required this.purchase, super.key});
  final StockPurchaseModel purchase;
  @override
  ConsumerState<ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends ConsumerState<ReceiptDialog> {
  final note = TextEditingController();
  final quantities = <int, TextEditingController>{};
  bool saving = false;
  String? idempotencyKey;
  @override
  void dispose() {
    note.dispose();
    for (final controller in quantities.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Penerimaan Barang'),
    content: SizedBox(
      width: 700,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...widget.purchase.details
                .where((d) => d.quantity > d.receivedQuantity)
                .map((detail) {
                  final controller = quantities.putIfAbsent(
                    detail.id,
                    () => TextEditingController(),
                  );
                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          detail.product?.name ?? 'Produk #${detail.productId}',
                        ),
                      ),
                      Text('Sisa ${detail.quantity - detail.receivedQuantity}'),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 110,
                        child: TextField(
                          controller: controller,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Diterima',
                          ),
                        ),
                      ),
                    ],
                  );
                }),
            TextField(
              controller: note,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Catatan'),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: saving ? null : _submit,
        child: saving
            ? const CircularProgressIndicator()
            : const Text('Simpan'),
      ),
    ],
  );
  Future<void> _submit() async {
    final details = <ReceiptDetailInput>[];
    for (final entry in quantities.entries) {
      final quantity = int.tryParse(entry.value.text) ?? 0;
      if (quantity > 0) {
        details.add(
          ReceiptDetailInput(purchaseDetailId: entry.key, quantity: quantity),
        );
      }
    }
    if (details.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi minimal satu kuantitas penerimaan.')),
      );
      return;
    }
    setState(() => saving = true);
    try {
      await ref
          .read(stockPurchaseMutationProvider.notifier)
          .receive(
            widget.purchase.id,
            note: note.text.trim().isEmpty ? null : note.text.trim(),
            details: details,
          );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (error, stackTrace) {
      developer.log(
        'save_failed',
        name: 'power_gym.purchase',
        error: error,
        stackTrace: stackTrace,
      );

      if (!mounted) return;
      setState(() => saving = false);

      await AppFeedback.showException(
        context,
        title: 'Gagal Mencatat Penerimaan',
        error: error,
      );
    }
  }
}

class ConfirmPurchaseDialog extends ConsumerWidget {
  const ConfirmPurchaseDialog({required this.purchase, super.key});
  final StockPurchaseModel purchase;
  @override
  Widget build(BuildContext context, WidgetRef ref) => AlertDialog(
    title: const Text('Konfirmasi Pesanan'),
    content: const Text(
      'Konfirmasi bahwa pembelian sudah dipesan kepada supplier? Detail akan terkunci.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () async {
          try {
            await ref
                .read(stockPurchaseMutationProvider.notifier)
                .confirmPurchase(purchase.id);
            if (context.mounted) Navigator.pop(context);
          } catch (error) {
            if (context.mounted) {
              await AppFeedback.showException(
                context,
                title: 'Gagal Mengonfirmasi Pembelian',
                error: error,
              );
            }
          }
        },
        child: const Text('Konfirmasi'),
      ),
    ],
  );
}

class PayPurchaseDialog extends ConsumerWidget {
  const PayPurchaseDialog({required this.purchase, super.key});
  final StockPurchaseModel purchase;
  @override
  Widget build(BuildContext context, WidgetRef ref) => AlertDialog(
    title: const Text('Pelunasan Pembelian'),
    content: Text(
      'Lunasi pembelian ${purchase.code} sebesar ${formatRupiahValue(purchase.total)}?',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () async {
          try {
            await ref
                .read(stockPurchaseMutationProvider.notifier)
                .payPurchase(purchase.id);
            if (context.mounted) Navigator.pop(context);
          } catch (error) {
            if (context.mounted) {
              await AppFeedback.showException(
                context,
                title: 'Gagal Melunasi Pembelian',
                error: error,
              );
            }
          }
        },
        child: const Text('Lunasi'),
      ),
    ],
  );
}

class StockPurchaseFormDialog extends ConsumerStatefulWidget {
  const StockPurchaseFormDialog({this.purchase, super.key});
  final StockPurchaseModel? purchase;
  @override
  ConsumerState<StockPurchaseFormDialog> createState() =>
      _StockPurchaseFormDialogState();
}

class _StockPurchaseFormDialogState
    extends ConsumerState<StockPurchaseFormDialog> {
  int? requestId, supplierId;
  SupplierModel? selectedSupplier;
  PurchaseRequestModel? selectedRequest;
  String paymentMethod = 'tunai';
  final rows = <_PurchaseInputRow>[];
  bool saving = false;
  String? idempotencyKey;

  @override
  void initState() {
    super.initState();
    supplierId = widget.purchase?.supplierId;
    requestId = widget.purchase?.requestId;
    final summary = widget.purchase?.supplier;
    if (summary != null) {
      selectedSupplier = SupplierModel(
        id: summary.id,
        code: summary.code,
        name: summary.name,
        phone: null,
        address: null,
        status: summary.status ?? 'aktif',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final requestSource = ref.read(purchaseRequestSelectionDataSourceProvider);
    final supplierSource = ref.read(supplierSelectionDataSourceProvider);
    return AlertDialog(
      title: Text(
        widget.purchase == null ? 'Buat Pembelian Stok' : 'Edit Pembelian Stok',
      ),
      content: SizedBox(
        width: 760,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.purchase == null)
                SelectionField<PurchaseRequestModel>(
                  label: 'Permintaan disetujui',
                  source: requestSource,
                  value: selectedRequest,
                  onChanged: (value) => setState(() {
                    selectedRequest = value;
                    requestId = value?.id;
                    rows
                      ..clear()
                      ..addAll(
                        value?.details
                                .where((d) => d.remaining > 0)
                                .map(_PurchaseInputRow.fromRequest) ??
                            const <_PurchaseInputRow>[],
                      );
                  }),
                  validator: (value) =>
                      value == null ? 'Pilih permintaan.' : null,
                )
              else
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Permintaan disetujui',
                  ),
                  child: Text(
                    widget.purchase?.request?.code ??
                        'Permintaan #${widget.purchase?.requestId}',
                  ),
                ),
              SelectionField<SupplierModel>(
                label: 'Supplier',
                source: supplierSource,
                value: selectedSupplier,
                onChanged: (value) => setState(() {
                  selectedSupplier = value;
                  supplierId = value?.id;
                }),
                validator: (value) => value == null ? 'Pilih supplier.' : null,
              ),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Metode pembayaran',
                ),
                initialValue: paymentMethod,
                items: const [
                  DropdownMenuItem(value: 'tunai', child: Text('Tunai')),
                  DropdownMenuItem(value: 'transfer', child: Text('Transfer')),
                ],
                onChanged: (value) =>
                    setState(() => paymentMethod = value ?? 'tunai'),
              ),
              const SizedBox(height: 12),
              ...rows.map((row) => _PurchaseInputRowWidget(row: row)),
              if (rows.isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Total: ${formatRupiahValue(rows.fold<String>('0', (sum, row) => _addDecimal(sum, row.subtotal)))}',
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: saving ? null : _save,
          child: saving
              ? const CircularProgressIndicator()
              : const Text('Simpan'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (supplierId == null ||
        (requestId == null && widget.purchase == null) ||
        rows.any(
          (row) => row.quantity.text.isEmpty || row.price.text.isEmpty,
        )) {
      return;
    }
    setState(() => saving = true);
    try {
      final controller = ref.read(stockPurchaseMutationProvider.notifier);
      final details = rows
          .map(
            (row) => StockPurchaseDetailInput(
              productId: row.productId,
              quantity: int.tryParse(row.quantity.text) ?? 0,
              unitPrice: row.price.text,
            ),
          )
          .toList();
      if (widget.purchase == null) {
        idempotencyKey ??= _newIdempotencyKey();
        final created = await controller.create(
          requestId: requestId!,
          supplierId: supplierId!,
          paymentMethod: paymentMethod,
          details: details,
          idempotencyKey: idempotencyKey!,
        );
        if (!mounted) return;
        Navigator.pop(context, created);
      } else {
        await controller.updatePurchase(
          widget.purchase!.id,
          supplierId: supplierId!,
          paymentMethod: paymentMethod,
          details: details,
        );
      }
      if (widget.purchase != null) {
        if (!mounted) return;
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => saving = false);
      await AppFeedback.showException(
        context,
        title: 'Gagal Menyimpan Pembelian',
        error: error,
      );
    }
  }

  String _newIdempotencyKey() =>
      'purchase-create-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
}

class _PurchaseInputRow {
  _PurchaseInputRow({
    required this.productId,
    required this.label,
    required this.maxQuantity,
    String? quantity,
    String? price,
  }) : quantity = TextEditingController(text: quantity ?? ''),
       price = TextEditingController(text: price ?? '');
  factory _PurchaseInputRow.fromRequest(PurchaseRequestDetailModel detail) =>
      _PurchaseInputRow(
        productId: detail.productId,
        label: detail.product?.name ?? 'Produk #${detail.productId}',
        maxQuantity: detail.remaining,
        quantity: '${detail.remaining}',
      );
  final int productId, maxQuantity;
  final String label;
  final TextEditingController quantity, price;
  String get subtotal => _multiplyDecimal(quantity.text, price.text);
}

class _PurchaseInputRowWidget extends StatelessWidget {
  const _PurchaseInputRowWidget({required this.row});
  final _PurchaseInputRow row;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(row.label)),
      SizedBox(
        width: 110,
        child: TextField(
          controller: row.quantity,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'Qty ≤ ${row.maxQuantity}'),
        ),
      ),
      const SizedBox(width: 10),
      SizedBox(
        width: 150,
        child: TextField(
          controller: row.price,
          decoration: const InputDecoration(labelText: 'Harga satuan'),
        ),
      ),
    ],
  );
}

class PurchaseCancelDialog extends ConsumerStatefulWidget {
  const PurchaseCancelDialog({required this.purchase, super.key});
  final StockPurchaseModel purchase;
  @override
  ConsumerState<PurchaseCancelDialog> createState() =>
      _PurchaseCancelDialogState();
}

class _PurchaseCancelDialogState extends ConsumerState<PurchaseCancelDialog> {
  final reason = TextEditingController();
  final dialogNavigator = GlobalKey<NavigatorState>();
  bool saving = false;
  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Batalkan pembelian'),
    content: TextField(
      controller: reason,
      maxLines: 3,
      decoration: const InputDecoration(labelText: 'Alasan pembatalan'),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: saving
            ? null
            : () async {
                if (reason.text.trim().isEmpty) return;
                setState(() => saving = true);
                try {
                  await ref
                      .read(stockPurchaseMutationProvider.notifier)
                      .cancel(widget.purchase.id, reason: reason.text.trim());
                  if (!mounted) return;
                  if (dialogNavigator.currentContext != null) {
                    Navigator.pop(dialogNavigator.currentContext!);
                  }
                } catch (_) {
                  if (mounted) setState(() => saving = false);
                }
              },
        child: const Text('Konfirmasi'),
      ),
    ],
  );
}

String _multiplyDecimal(String quantity, String price) {
  final q = int.tryParse(quantity) ?? 0;
  final p = price.replaceAll(',', '.');
  final value = double.tryParse(p) ?? 0;
  return (q * value).toStringAsFixed(2);
}

String _addDecimal(String left, String right) =>
    ((double.tryParse(left) ?? 0) + (double.tryParse(right) ?? 0))
        .toStringAsFixed(2);
