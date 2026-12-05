import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';

import '../../../core/exceptions/app_exception.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/feedback_dialog.dart';
import '../../../shared/widgets/transaction_toolbar.dart';
import '../../authentication/presentation/auth_providers.dart';
import 'package:powergym_desktop/features/master_data/data/master_data_models.dart';
import '../../master_data/presentation/selection/selection_providers.dart';
import '../../../shared/selection/selection_field.dart';
import '../../../shared/selection/selection_data_source.dart';
import '../data/purchase_request_models.dart';
import '../data/purchase_request_repository.dart';
import 'purchase_request_providers.dart';
import '../../../shared/utils/display_formatters.dart';
import '../../../shared/utils/ui_copy.dart';

class PurchaseRequestsPage extends ConsumerStatefulWidget {
  const PurchaseRequestsPage({super.key});
  @override
  ConsumerState<PurchaseRequestsPage> createState() =>
      _PurchaseRequestsPageState();
}

class _PurchaseRequestsPageState extends ConsumerState<PurchaseRequestsPage> {
  PurchaseRequestListFilter filter = const PurchaseRequestListFilter();
  final searchController = TextEditingController();
  Timer? _searchDebounce;
  bool canWrite(NavigationRole? role) => role == NavigationRole.admin;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(purchaseRequestListProvider(filter));
    final role = ref.watch(authControllerProvider).user?.navigationRole;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TransactionToolbar(
            leading: SegmentedButton<String>(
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
            filters: [
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: filter.status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Semua')),
                    DropdownMenuItem(value: 'pending', child: Text('Pending')),
                    DropdownMenuItem(
                      value: 'disetujui',
                      child: Text('Disetujui'),
                    ),
                    DropdownMenuItem(value: 'ditolak', child: Text('Ditolak')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      filter = filter.copyWith(
                        status: value,
                        page: 1,
                        clearStatus: value == null,
                      );
                    });
                  },
                ),
              ),
            ],
            center: canWrite(role)
                ? FilledButton.icon(
                    onPressed: () => _edit(),
                    icon: const Icon(Icons.add),
                    label: const Text('Buat Permintaan'),
                  )
                : null,
            search: TextField(
              controller: searchController,
              onChanged: _onSearchChanged,
              decoration: const InputDecoration(
                labelText: 'Cari permintaan',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _errorFrom(error),
              data: (result) => _body(role, result),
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

  Widget _errorFrom(Object error) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          error is AppException
              ? error.userMessage
              : 'Permintaan pembelian tidak dapat dimuat.',
        ),
        FilledButton(
          onPressed: () => ref.invalidate(purchaseRequestListProvider(filter)),
          child: const Text('Coba lagi'),
        ),
      ],
    ),
  );
  Widget _body(NavigationRole? role, PageResult<PurchaseRequestModel> result) {
    final items = result.items;
    if (items.isEmpty) {
      final hasCriteria =
          filter.search.trim().isNotEmpty ||
          filter.status != null ||
          filter.lifecycle != 'semua';
      return Center(
        child: Text(
          UiCopy.emptyList(
            entity: 'Permintaan pembelian',
            hasCriteria: hasCriteria,
            initialMessage: 'Belum ada permintaan pembelian.',
          ),
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: AppDataTable<PurchaseRequestModel>(
            items: items,
            columns: [
              AppTableColumn(
                label: 'Kode',
                width: 190,
                cell: (x, _) => Text(
                  x.code,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              AppTableColumn(
                label: 'Tanggal',
                width: 180,
                cell: (x, _) => Text(
                  formatWibDateTime(x.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AppTableColumn(
                label: 'Pengaju',
                width: 170,
                cell: (x, _) => Text(x.applicant ?? '-'),
              ),
              AppTableColumn(
                label: 'Penyetuju',
                width: 170,
                cell: (x, _) => Text(x.approver ?? '-'),
              ),
              AppTableColumn(
                label: 'Status',
                width: 120,
                cell: (x, _) => _status(x.status),
              ),
              AppTableColumn(
                label: 'Aksi',
                width: 145,
                cell: (x, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Detail',
                      onPressed: () => _detail(x),
                      icon: const Icon(Icons.visibility_outlined),
                    ),
                    if (canWrite(role) && x.status != 'ditolak')
                      IconButton(
                        tooltip: 'Edit',
                        onPressed: () => _edit(x),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    if (role == NavigationRole.owner && x.status == 'pending')
                      IconButton(
                        tooltip: 'Keputusan',
                        onPressed: () => _decide(x),
                        icon: const Icon(
                          Icons.gavel_outlined,
                          color: AppColors.primary,
                        ),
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
              ? () {
                  setState(
                    () => filter = filter.copyWith(page: filter.page - 1),
                  );
                }
              : null,
          onNext: result.meta.currentPage < result.meta.lastPage
              ? () {
                  setState(
                    () => filter = filter.copyWith(page: filter.page + 1),
                  );
                }
              : null,
        ),
      ],
    );
  }

  Widget _status(String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color:
          (value == 'disetujui'
                  ? AppColors.success
                  : value == 'ditolak'
                  ? AppColors.error
                  : AppColors.warning)
              .withValues(alpha: .14),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(UiCopy.statusLabel(value)),
  );
  Future<void> _detail(PurchaseRequestModel item) async {
    final data = await ref
        .read(purchaseRequestRepositoryProvider)
        .detail(item.id);
    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => PurchaseRequestDetailDialog(data: data),
      );
    }
  }

  Future<void> _edit([PurchaseRequestModel? item]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => PurchaseRequestForm(
        repository: ref.read(purchaseRequestRepositoryProvider),
        productSource: ref.read(productSelectionDataSourceProvider),
        item: item,
      ),
    );
    if (saved == true) ref.invalidate(purchaseRequestListProvider(filter));
  }

  Future<void> _decide(PurchaseRequestModel item) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => PurchaseRequestDecisionDialog(
        repository: ref.read(purchaseRequestRepositoryProvider),
        item: item,
      ),
    );
    if (saved == true) ref.invalidate(purchaseRequestListProvider(filter));
  }
}

class PurchaseRequestDetailDialog extends StatelessWidget {
  const PurchaseRequestDetailDialog({required this.data, super.key});
  final PurchaseRequestModel data;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(data.code),
    content: SizedBox(
      width: 650,
      child: ListView(
        shrinkWrap: true,
        children: [
          Text('Status: ${data.status}'),
          Text('Pengaju: ${data.applicant ?? '-'}'),
          Text('Alasan: ${data.reason.isEmpty ? '-' : data.reason}'),
          const Divider(),
          ...data.details.map(
            (d) => ListTile(
              title: Text(d.product?.name ?? 'Produk #${d.productId}'),
              subtitle: Text(
                'Diminta: ${d.requested} • Disetujui: ${d.approved?.toString() ?? 'Belum diputuskan'}',
              ),
              trailing: Text(d.product?.status ?? ''),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  );
}

class PurchaseRequestForm extends StatefulWidget {
  const PurchaseRequestForm({
    required this.repository,
    required this.productSource,
    this.item,
    super.key,
  });
  final PurchaseRequestRepository repository;
  final SelectionDataSource<ProductModel> productSource;
  final PurchaseRequestModel? item;
  @override
  State<PurchaseRequestForm> createState() => _PurchaseRequestFormState();
}

class _PurchaseRequestFormState extends State<PurchaseRequestForm> {
  final reason = TextEditingController(), note = TextEditingController();
  final rows = <_RequestRow>[];
  bool saving = false;
  String? error;
  @override
  void initState() {
    super.initState();
    reason.text = widget.item?.reason ?? '';
    note.text = widget.item?.note ?? '';
    if (widget.item != null) {
      rows.addAll(
        widget.item!.details.map(
          (d) => _RequestRow(
            productId: d.productId,
            product: d.product,
            quantity: TextEditingController(text: '${d.requested}'),
            note: TextEditingController(text: d.note),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    reason.dispose();
    note.dispose();
    for (final row in rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (rows.isEmpty) {
      setState(() => error = 'Tambahkan minimal satu produk.');
      return;
    }
    final ids = <int>{};
    final details = <Map<String, dynamic>>[];
    for (final row in rows) {
      final quantity = int.tryParse(row.quantity.text);
      if (row.productId == null ||
          quantity == null ||
          quantity < 1 ||
          !ids.add(row.productId!)) {
        setState(
          () => error =
              'Produk harus unik dan jumlah harus lebih besar dari nol.',
        );
        return;
      }
      details.add({
        'id_produk': row.productId,
        'jumlah_diminta': quantity,
        'catatan': row.note.text.isEmpty ? null : row.note.text,
      });
    }
    setState(() => saving = true);
    try {
      if (widget.item == null) {
        await widget.repository.create(
          reason: reason.text,
          note: note.text,
          details: details,
        );
      } else {
        await widget.repository.update(
          widget.item!.id,
          reason: reason.text,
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
        await AppFeedback.showException(
          context,
          title: 'Gagal Menyimpan Permintaan',
          error: e,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.item == null
            ? 'Buat Permintaan Pembelian'
            : 'Edit Permintaan Pembelian',
      ),
      content: SizedBox(
        width: 760,
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: reason,
                decoration: const InputDecoration(labelText: 'Alasan'),
              ),
              TextField(
                controller: note,
                decoration: const InputDecoration(labelText: 'Catatan'),
              ),
              const SizedBox(height: 16),
              ...rows.asMap().entries.map(
                (entry) => Row(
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
                      width: 110,
                      child: TextField(
                        controller: entry.value.quantity,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Jumlah diminta',
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        final row = rows.removeAt(entry.key);
                        row.dispose();
                        setState(() {});
                      },
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => rows.add(_RequestRow())),
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah produk'),
                ),
              ),
              error == null
                  ? const SizedBox.shrink()
                  : Text(
                      error!,
                      style: const TextStyle(color: AppColors.error),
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

class _RequestRow {
  _RequestRow({
    this.productId,
    this.product,
    TextEditingController? quantity,
    TextEditingController? note,
  }) : quantity = quantity ?? TextEditingController(),
       note = note ?? TextEditingController();
  int? productId;
  ProductModel? product;
  final TextEditingController quantity, note;
  void dispose() {
    quantity.dispose();
    note.dispose();
  }
}

class PurchaseRequestDecisionDialog extends StatefulWidget {
  const PurchaseRequestDecisionDialog({
    required this.repository,
    required this.item,
    super.key,
  });
  final PurchaseRequestRepository repository;
  final PurchaseRequestModel item;
  @override
  State<PurchaseRequestDecisionDialog> createState() =>
      _PurchaseRequestDecisionDialogState();
}

class _PurchaseRequestDecisionDialogState
    extends State<PurchaseRequestDecisionDialog> {
  late final List<TextEditingController> values;
  final note = TextEditingController();
  bool saving = false;
  String? error;
  @override
  void initState() {
    super.initState();
    values = widget.item.details
        .map((d) => TextEditingController(text: '${d.requested}'))
        .toList();
  }

  @override
  void dispose() {
    for (final value in values) {
      value.dispose();
    }
    note.dispose();
    super.dispose();
  }

  Future<void> save(String status) async {
    for (var i = 0; i < values.length; i++) {
      final quantity = int.tryParse(values[i].text);
      if (quantity == null ||
          quantity < 0 ||
          quantity > widget.item.details[i].requested) {
        setState(
          () => error = 'Jumlah persetujuan harus berada pada rentang 0 sampai jumlah diminta.',
        );
        return;
      }
    }
    final approved = values.map((value) => int.parse(value.text)).toList();
    if ((approved.every((q) => q == 0)) != (status == 'ditolak')) {
      setState(
        () => error = 'Status harus sesuai dengan jumlah persetujuan detail.',
      );
      return;
    }
    setState(() => saving = true);
    try {
      await widget.repository.decide(
        widget.item.id,
        status: status,
        note: note.text,
        details: [
          for (var i = 0; i < approved.length; i++)
            {
              'id_detail_permintaan': widget.item.details[i].id,
              'jumlah_disetujui': approved[i],
            },
        ],
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = describeException(e);
          saving = false;
        });
        await AppFeedback.showException(
          context,
          title: 'Gagal Menyimpan Keputusan',
          error: e,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Keputusan ${widget.item.code}'),
    content: SizedBox(
      width: 650,
      child: ListView(
        shrinkWrap: true,
        children: [
          ...widget.item.details.asMap().entries.map(
            (entry) => Row(
              children: [
                Expanded(
                  child: Text(
                    entry.value.product?.name ??
                        'Produk #${entry.value.productId}',
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: TextField(
                    controller: values[entry.key],
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Disetujui'),
                  ),
                ),
              ],
            ),
          ),
          TextField(
            controller: note,
            decoration: const InputDecoration(labelText: 'Catatan'),
          ),
          if (error != null)
            Text(error!, style: const TextStyle(color: AppColors.error)),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: saving ? null : () => save('ditolak'),
        child: const Text('Tolak'),
      ),
      FilledButton(
        onPressed: saving ? null : () => save('disetujui'),
        child: const Text('Simpan Keputusan'),
      ),
    ],
  );
}
