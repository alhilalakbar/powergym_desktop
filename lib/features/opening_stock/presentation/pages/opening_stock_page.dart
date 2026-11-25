import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/core/navigation/app_navigation.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/presentation/selection/selection_providers.dart';
import 'package:powergym_desktop/shared/selection/selection_field.dart';
import 'package:powergym_desktop/shared/selection/selection_data_source.dart';
import 'package:powergym_desktop/features/opening_stock/data/models/opening_stock_models.dart';
import 'package:powergym_desktop/features/opening_stock/data/repositories/opening_stock_repository.dart';
import 'package:powergym_desktop/features/opening_stock/presentation/providers/opening_stock_providers.dart';
import 'package:powergym_desktop/shared/utils/display_formatters.dart';

class OpeningStockPage extends ConsumerStatefulWidget {
  const OpeningStockPage({super.key});

  @override
  ConsumerState<OpeningStockPage> createState() => _OpeningStockPageState();
}

class _OpeningStockPageState extends ConsumerState<OpeningStockPage> {
  final search = TextEditingController();

  int page = 1;
  bool loading = true;
  bool detailOpening = false;
  Object? error;

  PageResult<OpeningStockModel>? result;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final value = await ref
          .read(openingStockRepositoryProvider)
          .list(page: page, search: search.text);

      if (mounted) {
        setState(() {
          result = value;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = describeException(e);
          loading = false;
        });
      }
    }
  }

  Future<void> _form([OpeningStockModel? item]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => OpeningStockForm(
        repository: ref.read(openingStockRepositoryProvider),
        productSource: ref.read(productSelectionDataSourceProvider),
        item: item,
      ),
    );

    if (!mounted) return;

    if (saved == true) {
      await _load();

      if (!mounted) return;

      await AppFeedback.showSuccess(
        context,
        title: 'Draft Tersimpan',
        message: 'Draft stok awal berhasil disimpan.',
      );
    }
  }

  Future<void> _post(OpeningStockModel item) async {
    final ok = await AppFeedback.confirm(
      context,
      title: 'Posting stok awal?',
      message: 'Posting akan menambah stok operasional dan tidak dapat dibatalkan melalui operasi biasa.',
      confirmLabel: 'Posting',
      destructive: true,
    );

    if (!mounted || !ok) return;

    try {
      await ref.read(openingStockRepositoryProvider).post(item.id);
      await _load();
    } catch (e) {
      if (mounted) {
        await AppFeedback.showException(
          context,
          title: 'Gagal Posting Stok Awal',
          error: e,
        );
      }
    }
  }

  Future<void> _delete(OpeningStockModel item) async {
    final confirmed = await AppFeedback.confirm(
      context,
      title: 'Hapus draft?',
      message: 'Draft stok awal akan dihapus dan tidak memengaruhi stok operasional.',
      confirmLabel: 'Hapus',
      destructive: true,
    );

    if (!mounted || !confirmed) return;

    try {
      await ref.read(openingStockRepositoryProvider).delete(item.id);
      await _load();
    } catch (e) {
      if (mounted) {
        await AppFeedback.showException(
          context,
          title: 'Gagal Menghapus Draft',
          error: e,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canWrite =
        ref.watch(authControllerProvider).user?.navigationRole ==
        NavigationRole.admin;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TransactionToolbar(
            leading: IconButton(
              tooltip: 'Refresh',
              onPressed: loading ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
            center: canWrite
                ? FilledButton.icon(
                    onPressed: loading ? null : () => _form(),
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Draft'),
                  )
                : null,
            search: TextField(
              controller: search,
              onChanged: _onSearchChanged,
              decoration: const InputDecoration(
                labelText: 'Cari kode, catatan, pengguna, produk',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                ? _error()
                : _body(canWrite),
          ),
        ],
      ),
    );
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();

    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;

      setState(() => page = 1);
      _load();
    });
  }

  Widget _error() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          error is AppException
              ? (error as AppException).message
              : 'Gagal memuat stok awal',
        ),
        FilledButton(onPressed: _load, child: const Text('Coba lagi')),
      ],
    ),
  );

  Widget _body(bool canWrite) {
    final items = result?.items ?? const <OpeningStockModel>[];

    if (items.isEmpty) {
      return Center(
        child: Text(
          search.text.trim().isEmpty
              ? 'Belum ada dokumen stok awal.'
              : 'Dokumen stok awal tidak ditemukan.',
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final actionWidth = canWrite ? 176.0 : 76.0;
        final tableHeight = math.min(392.0, 48.0 + items.length * 64.0 + 8.0);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: tableHeight,
              child: AppDataTable<OpeningStockModel>(
                items: items,
                columns: [
                  AppTableColumn(
                    label: 'Kode',
                    width: 180,
                    cell: (x, _) => _cell(x.code, bold: true),
                  ),
                  AppTableColumn(
                    label: 'Tanggal & waktu',
                    width: 205,
                    cell: (x, _) => _cell(_formatDateTime(x.date)),
                  ),
                  AppTableColumn(
                    label: 'Status',
                    width: 112,
                    cell: (x, _) => _status(x.status),
                  ),
                  AppTableColumn(
                    label: 'Pengguna',
                    width: 180,
                    cell: (x, _) => _cell(x.userName ?? '-'),
                  ),
                  AppTableColumn(
                    label: 'Total',
                    width: 145,
                    numeric: true,
                    cell: (x, _) =>
                        _cell(formatRupiah(x.total), align: TextAlign.right),
                  ),
                  AppTableColumn(
                    label: 'Aksi',
                    width: actionWidth,
                    cell: (x, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Detail',
                          onPressed: () => _detail(x),
                          icon: const Icon(Icons.visibility_outlined),
                        ),
                        if (canWrite && x.status == 'draft') ...[
                          IconButton(
                            tooltip: 'Edit',
                            onPressed: () => _form(x),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Posting',
                            onPressed: () => _post(x),
                            icon: const Icon(
                              Icons.publish_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus',
                            onPressed: () => _delete(x),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            AppTablePagination(
              meta: result!.meta,
              onPrevious: result!.meta.currentPage > 1
                  ? () {
                      page--;
                      _load();
                    }
                  : null,
              onNext: result!.meta.currentPage < result!.meta.lastPage
                  ? () {
                      page++;
                      _load();
                    }
                  : null,
            ),
          ],
        );
      },
    );
  }

  Widget _cell(
    String value, {
    bool bold = false,
    TextAlign align = TextAlign.left,
  }) => Text(
    value,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    textAlign: align,
    style: bold ? const TextStyle(fontWeight: FontWeight.w600) : null,
  );

  Widget _status(String status) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: (status == 'posted' ? AppColors.success : AppColors.warning)
          .withValues(alpha: .14),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(
      status.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
  );

  String _formatDateTime(String value) => formatWibDateTime(value);

  Future<void> _detail(OpeningStockModel item) async {
    if (detailOpening) return;

    detailOpening = true;

    try {
      final data = await ref
          .read(openingStockRepositoryProvider)
          .detail(item.id);

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (_) => OpeningStockDetailDialog(data: data),
      );
    } catch (e) {
      if (mounted) {
        await AppFeedback.showException(
          context,
          title: 'Gagal Memuat Detail Stok Awal',
          error: e,
        );
      }
    } finally {
      detailOpening = false;
    }
  }
}

class OpeningStockDetailDialog extends StatelessWidget {
  const OpeningStockDetailDialog({required this.data, super.key});

  final OpeningStockModel data;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(data.code),
    content: SizedBox(
      width: 620,
      child: ListView(
        shrinkWrap: true,
        children: [
          Text('Status: ${data.status}'),
          Text('Catatan: ${data.note.isEmpty ? '-' : data.note}'),
          const SizedBox(height: 12),
          ...data.details.map(
            (d) => ListTile(
              title: Text(d.product?.name ?? 'Produk #${d.productId}'),
              subtitle: Text('${d.quantity} x ${formatRupiah(d.cost)}'),
              trailing: Text(formatRupiah(d.subtotal)),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Tutup'),
      ),
    ],
  );
}

class OpeningStockForm extends StatefulWidget {
  const OpeningStockForm({
    required this.repository,
    required this.productSource,
    this.item,
    super.key,
  });

  final OpeningStockRepository repository;
  final SelectionDataSource<ProductModel> productSource;
  final OpeningStockModel? item;

  @override
  State<OpeningStockForm> createState() => _OpeningStockFormState();
}

class _OpeningStockFormState extends State<OpeningStockForm> {
  final note = TextEditingController();
  final rows = <_RowData>[];

  bool saving = false;
  Object? error;

  @override
  void initState() {
    super.initState();

    note.text = widget.item?.note ?? '';

    if (widget.item != null) {
      rows.addAll(
        widget.item!.details.map(
          (d) => _RowData(
            productId: d.productId,
            product: d.product,
            quantity: TextEditingController(text: '${d.quantity}'),
            cost: TextEditingController(text: d.cost),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    note.dispose();

    for (final r in rows) {
      r.dispose();
    }

    super.dispose();
  }

  void addRow() {
    setState(() => rows.add(_RowData()));
  }

  void removeRow(int i) {
    final r = rows.removeAt(i);
    r.dispose();

    setState(() {});
  }

  Future<void> save() async {
    if (rows.isEmpty) {
      setState(() => error = 'Tambahkan minimal satu produk.');
      return;
    }

    final details = <Map<String, dynamic>>[];

    for (final r in rows) {
      final q = int.tryParse(r.quantity.text);
      final c = double.tryParse(r.cost.text.replaceAll(',', '.'));

      if (r.productId == null || q == null || q < 1 || c == null || c < 0) {
        setState(
          () => error =
              'Lengkapi produk, jumlah, dan harga perolehan dengan benar.',
        );
        return;
      }

      details.add({
        'id_produk': r.productId,
        'jumlah': q,
        'harga_perolehan_satuan': c,
      });
    }

    setState(() => saving = true);

    try {
      if (widget.item == null) {
        await widget.repository.create(note: note.text, details: details);
      } else {
        await widget.repository.update(
          widget.item!.id,
          note: note.text,
          details: details,
        );
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = describeException(e);
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.item == null ? 'Tambah Draft Stok Awal' : 'Edit Draft Stok Awal',
      ),
      content: SizedBox(
        width: 760,
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: note,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Catatan'),
              ),
              const SizedBox(height: 16),
              ...rows.asMap().entries.map(
                (entry) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SelectionField<ProductModel>(
                        label: 'Produk',
                        source: widget.productSource,
                        value: entry.value.product,
                        onChanged: (value) => setState(() {
                          entry.value.product = value;
                          entry.value.productId = value?.id;
                        }),
                        validator: (value) =>
                            value == null ? 'Pilih produk.' : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 100,
                      child: TextField(
                        controller: entry.value.quantity,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Jumlah'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 150,
                      child: TextField(
                        controller: entry.value.cost,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Harga/unit',
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => removeRow(entry.key),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: addRow,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah produk'),
                ),
              ),
              if (error != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    error is String
                        ? error as String
                        : describeException(error!),
                    style: const TextStyle(color: AppColors.error),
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
          onPressed: saving ? null : save,
          child: saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}

class _RowData {
  _RowData({
    this.productId,
    this.product,
    TextEditingController? quantity,
    TextEditingController? cost,
  }) : quantity = quantity ?? TextEditingController(),
       cost = cost ?? TextEditingController();

  int? productId;
  ProductModel? product;
  final TextEditingController quantity;
  final TextEditingController cost;

  void dispose() {
    quantity.dispose();
    cost.dispose();
  }
}
