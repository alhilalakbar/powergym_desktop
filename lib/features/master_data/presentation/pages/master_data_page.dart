// ignore_for_file: curly_braces_in_flow_control_structures, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/data/repositories/master_data_repository.dart';
import 'package:powergym_desktop/features/master_data/presentation/providers/master_data_providers.dart';

export '../providers/master_data_providers.dart';

class MasterDataPage extends ConsumerStatefulWidget {
  const MasterDataPage({
    required this.kind,
    this.initialLowStockOnly = false,
    super.key,
  });
  final String kind;
  final bool initialLowStockOnly;
  @override
  ConsumerState<MasterDataPage> createState() => _MasterDataPageState();
}

class _MasterDataPageState extends ConsumerState<MasterDataPage> {
  final search = TextEditingController();
  int page = 1;
  int? categoryFilter;
  bool loading = true;
  late bool lowStockOnly;
  Object? error;
  PageResult<Object>? result;
  List<CategoryModel> categories = const [];
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    lowStockOnly = widget.initialLowStockOnly;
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
      final repo = ref.read(masterDataRepositoryProvider);
      if (widget.kind == 'categories') {
        final data = await repo.categories(page: page, search: search.text);
        result = data.cast<Object>();
      } else if (widget.kind == 'products') {
        final data = await repo.products(
          page: page,
          search: search.text,
          categoryId: categoryFilter,
          lowStockOnly: lowStockOnly,
        );
        result = data.cast<Object>();
        if (categories.isEmpty)
          categories = (await repo.categories(page: 1)).items;
      } else {
        result = (await repo.suppliers(
          page: page,
          search: search.text,
        )).cast<Object>();
      }
      setState(() => loading = false);
    } catch (e) {
      setState(() {
        error = e;
        loading = false;
      });
    }
  }

  Future<void> _save() async {
    await _load();
  }

  @override
  Widget build(BuildContext context) {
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
            center: FilledButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah'),
            ),
            filters: [
              if (widget.kind == 'products')
                SizedBox(
                  width: 220,
                  child: DropdownButtonFormField<int>(
                    value: categoryFilter ?? -1,
                    isExpanded: true,
                    menuMaxHeight: 320,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: [
                      const DropdownMenuItem<int>(
                        value: -1,
                        child: Text('Semua kategori'),
                      ),
                      ...categories.map(
                        (c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ),
                    ],
                    onChanged: (v) {
                      categoryFilter = v == -1 ? null : v;
                      page = 1;
                      _load();
                    },
                  ),
                ),
              if (widget.kind == 'products')
                FilterChip(
                  label: const Text('Stok minimum'),
                  selected: lowStockOnly,
                  onSelected: (selected) {
                    setState(() {
                      lowStockOnly = selected;
                      page = 1;
                    });
                    _load();
                  },
                ),
            ],
            search: TextField(
              controller: search,
              decoration: const InputDecoration(
                labelText: 'Cari',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                ? _error()
                : _body(),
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
        const Text('Data tidak dapat dimuat.'),
        FilledButton(onPressed: _load, child: const Text('Coba lagi')),
      ],
    ),
  );

  Widget _body() {
    final items = result?.items ?? const <Object>[];
    if (items.isEmpty) {
      return Center(
        child: Text(
          search.text.trim().isEmpty ? 'Belum ada data.' : 'Data tidak ditemukan dengan pencarian atau filter yang dipilih.',
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: AppDataTable<Object>(items: items, columns: _columns()),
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
  }

  List<AppTableColumn<Object>> _columns() {
    Widget text(String value, {bool bold = false}) => Text(
      value,
      overflow: TextOverflow.ellipsis,
      style: bold ? const TextStyle(fontWeight: FontWeight.w600) : null,
    );
    Widget actions(Object item) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: 'Edit data',
          child: IconButton(
            icon: const Icon(Icons.edit_outlined, size: 19),
            onPressed: () => _openForm(item),
          ),
        ),
        Tooltip(
          message: 'Pindahkan ke Recycle Bin',
          child: IconButton(
            icon: const Icon(
              Icons.delete_outline,
              size: 19,
              color: AppColors.error,
            ),
            onPressed: () => _deactivate(item),
          ),
        ),
      ],
    );
    final columns = <AppTableColumn<Object>>[
      AppTableColumn(
        label: 'No.',
        width: 42,
        numeric: true,
        cell: (_, i) => text(
          '${(result!.meta.currentPage - 1) * result!.meta.perPage + i + 1}',
        ),
      ),
    ];
    if (widget.kind == 'categories') {
      columns.addAll([
        AppTableColumn(
          label: 'Nama Kategori',
          width: 220,
          cell: (item, _) => text((item as CategoryModel).name, bold: true),
        ),
        AppTableColumn(
          label: 'Aksi',
          width: 110,
          cell: (item, _) => actions(item),
        ),
      ]);
    } else if (widget.kind == 'products') {
      columns.addAll([
        AppTableColumn(
          label: 'Kode Produk',
          width: 135,
          cell: (item, _) => text((item as ProductModel).code),
        ),
        AppTableColumn(
          label: 'Nama Produk',
          width: 300,
          cell: (item, _) {
            final product = item as ProductModel;
            return Tooltip(
              message: product.name,
              child: text(product.name, bold: true),
            );
          },
        ),
        AppTableColumn(
          label: 'Kategori',
          width: 150,
          cell: (item, _) {
            final p = item as ProductModel;
            final categoryName =
                p.categoryName ??
                categories
                    .where((c) => c.id == p.categoryId)
                    .map((c) => c.name)
                    .firstOrNull;
            return text(categoryName ?? '-');
          },
        ),
        AppTableColumn(
          label: 'Harga Jual',
          width: 120,
          numeric: true,
          cell: (item, _) => text(formatRupiah((item as ProductModel).price)),
        ),
        AppTableColumn(
          label: 'Stok',
          width: 100,
          numeric: true,
          cell: (item, _) {
            final product = item as ProductModel;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${product.stock}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  'Minimum: ${product.minimumStock}',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            );
          },
        ),
        AppTableColumn(
          label: 'Aksi',
          width: 110,
          cell: (item, _) => actions(item),
        ),
      ]);
    } else {
      columns.addAll([
        AppTableColumn(
          label: 'Kode Supplier',
          width: 135,
          cell: (item, _) => text((item as SupplierModel).code),
        ),
        AppTableColumn(
          label: 'Nama Supplier',
          width: 300,
          cell: (item, _) => text((item as SupplierModel).name, bold: true),
        ),
        AppTableColumn(
          label: 'Kontak',
          width: 180,
          cell: (item, _) {
            final s = item as SupplierModel;
            return text(s.phone ?? s.address ?? '-');
          },
        ),
        AppTableColumn(
          label: 'Alamat',
          width: 120,
          cell: (item, _) {
            final supplier = item as SupplierModel;
            return supplier.address == null || supplier.address!.trim().isEmpty
                ? text('-')
                : TextButton(
                    onPressed: () => _showAddress(supplier),
                    child: const Text('Lihat alamat'),
                  );
          },
        ),
        AppTableColumn(
          label: 'Aksi',
          width: 110,
          cell: (item, _) => actions(item),
        ),
      ]);
    }
    return columns;
  }

  Future<void> _openForm([Object? item]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _MasterDataForm(
        kind: widget.kind,
        item: item,
        repository: ref.read(masterDataRepositoryProvider),
        categories: categories,
      ),
    );
    if (saved == true) await _save();
  }

  void _showAddress(SupplierModel supplier) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${supplier.code} · ${supplier.name}'),
        content: SelectableText(supplier.address ?? '-'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _deactivate(Object item) async {
    final confirmed = await AppFeedback.confirm(
      context,
      title: 'Pindahkan data ke Recycle Bin?',
      message: 'Data dapat dipulihkan dari Recycle Bin.',
      confirmLabel: 'Pindahkan',
      destructive: true,
    );
    if (!confirmed) return;
    final repository = ref.read(masterDataRepositoryProvider);
    if (item is CategoryModel) await repository.deactivateCategory(item.id);
    if (item is ProductModel) await repository.deactivateProduct(item.id);
    if (item is SupplierModel) await repository.deactivateSupplier(item.id);
    await _load();
  }
}

class _MasterDataForm extends StatefulWidget {
  const _MasterDataForm({
    required this.kind,
    required this.repository,
    required this.categories,
    this.item,
  });
  final String kind;
  final Object? item;
  final MasterDataRepository repository;
  final List<CategoryModel> categories;
  @override
  State<_MasterDataForm> createState() => _MasterDataFormState();
}

class _MasterDataFormState extends State<_MasterDataForm> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController code,
      name,
      price,
      stock,
      minimum,
      maximum,
      phone,
      address;
  int? categoryId;
  bool saving = false;
  bool get editing => widget.item != null;
  @override
  void initState() {
    super.initState();
    final item = widget.item;
    code = TextEditingController();
    name = TextEditingController(
      text: item is CategoryModel
          ? item.name
          : item is ProductModel
          ? item.name
          : item is SupplierModel
          ? item.name
          : '',
    );
    price = TextEditingController(text: item is ProductModel ? item.price : '');
    stock = TextEditingController(text: item is ProductModel ? '' : '0');
    minimum = TextEditingController(
      text: item is ProductModel ? '${item.minimumStock}' : '',
    );
    maximum = TextEditingController(
      text: item is ProductModel ? '${item.maximumStock}' : '1',
    );
    phone = TextEditingController(
      text: item is SupplierModel ? item.phone : '',
    );
    address = TextEditingController(
      text: item is SupplierModel ? item.address : '',
    );
    if (item is ProductModel) categoryId = item.categoryId;
  }

  @override
  void dispose() {
    for (final c in [
      code,
      name,
      price,
      stock,
      minimum,
      maximum,
      phone,
      address,
    ])
      c.dispose();
    super.dispose();
  }

  String? requiredText(String? v) {
    if (v == null || v.trim().isEmpty) return 'Wajib diisi';
    return null;
  }

  String? nonNegativeNumber(String? value, {bool integer = false}) {
    final required = requiredText(value);
    if (required != null) return required;
    final parsed = integer
        ? int.tryParse(value!.trim())
        : double.tryParse(value!.trim());
    return parsed == null || parsed < 0
        ? 'Masukkan angka nol atau lebih yang valid.'
        : null;
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      if (widget.kind == 'categories') {
        if (editing)
          await widget.repository.updateCategory(
            (widget.item as CategoryModel).id,
            name.text.trim(),
          );
        else
          await widget.repository.createCategory(name.text.trim());
      } else if (widget.kind == 'products') {
        final payload = <String, dynamic>{
          'id_kategori_produk': categoryId,
          'nama_produk': name.text.trim(),
          'harga': double.parse(price.text),
          'stok_minimum': int.parse(minimum.text),
          'stok_maksimum': int.parse(maximum.text),
          'status_produk': editing
              ? (widget.item as ProductModel).status
              : 'aktif',
        };
        if (!editing) payload['stok'] = int.parse(stock.text);
        if (editing) {
          final old = (widget.item as ProductModel);
          await widget.repository.updateProduct(old.id, payload);
        } else
          await widget.repository.createProduct(payload);
      } else {
        final payload = {
          'nama_supplier': name.text.trim(),
          'nomor_telepon': phone.text.trim().isEmpty ? null : phone.text.trim(),
          'alamat_supplier': address.text.trim().isEmpty
              ? null
              : address.text.trim(),
          'status_supplier': editing
              ? (widget.item as SupplierModel).status
              : 'aktif',
        };
        if (editing) {
          final old = (widget.item as SupplierModel);
          await widget.repository.updateSupplier(old.id, payload);
        } else
          await widget.repository.createSupplier(payload);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        final details = e is ValidationException
            ? formatValidationErrors(e.errors)
            : '';
        final message = details.isEmpty
            ? describeException(e)
            : '${describeException(e)}\n$details';
        await AppFeedback.showError(
          context,
          title: 'Gagal Menyimpan Data',
          message: message,
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${editing ? 'Edit' : 'Tambah'} ${widget.kind}'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Nama'),
                  validator: requiredText,
                ),
                if (widget.kind == 'products') ...[
                  _categoryField(),
                  if (!editing)
                    TextFormField(
                      controller: stock,
                      decoration: const InputDecoration(labelText: 'Stok awal'),
                      keyboardType: TextInputType.number,
                      validator: (value) =>
                          nonNegativeNumber(value, integer: true),
                    ),
                  TextFormField(
                    controller: price,
                    decoration: const InputDecoration(labelText: 'Harga jual'),
                    keyboardType: TextInputType.number,
                    validator: (value) => nonNegativeNumber(value),
                  ),
                  TextFormField(
                    controller: minimum,
                    decoration: const InputDecoration(
                      labelText: 'Stok minimum',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) =>
                        nonNegativeNumber(value, integer: true),
                  ),
                  TextFormField(
                    controller: maximum,
                    decoration: const InputDecoration(
                      labelText: 'Stok maksimum',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      final error = nonNegativeNumber(value, integer: true);
                      if (error != null) return error;
                      final parsed = int.parse(value!.trim());
                      if (parsed < 1) return 'Stok maksimum minimal 1.';
                      if (parsed < (int.tryParse(minimum.text.trim()) ?? 0)) {
                        return 'Stok maksimum tidak boleh lebih kecil dari stok minimum.';
                      }
                      return null;
                    },
                  ),
                ],
                if (widget.kind == 'suppliers') ...[
                  TextFormField(
                    controller: phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor telepon',
                    ),
                  ),
                  TextFormField(
                    controller: address,
                    decoration: const InputDecoration(labelText: 'Alamat'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: saving ? null : submit,
          child: saving
              ? const CircularProgressIndicator()
              : const Text('Simpan'),
        ),
      ],
    );
  }

  Widget _categoryField() => DropdownButtonFormField<int>(
    value: categoryId,
    isExpanded: true,
    decoration: const InputDecoration(labelText: 'Kategori'),
    items: widget.categories
        .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
        .toList(),
    onChanged: (v) => setState(() => categoryId = v),
    validator: (v) => v == null ? 'Wajib diisi' : null,
  );
}
