// ignore_for_file: curly_braces_in_flow_control_structures, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';

import '../../../shared/widgets/feedback_dialog.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/transaction_toolbar.dart';
import '../data/master_data_models.dart';
import '../data/master_data_repository.dart';
import 'master_data_page.dart';

class MembershipPackagesPage extends ConsumerStatefulWidget {
  const MembershipPackagesPage({super.key});

  @override
  ConsumerState<MembershipPackagesPage> createState() =>
      _MembershipPackagesPageState();
}

class _MembershipPackagesPageState
    extends ConsumerState<MembershipPackagesPage> {
  final searchController = TextEditingController();
  int page = 1;
  bool loading = true;
  Object? error;
  PageResult<MembershipPackageModel>? result;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await ref
          .read(masterDataRepositoryProvider)
          .membershipPackages(page: page, search: searchController.text);
      if (!mounted) return;
      setState(() {
        result = data;
        loading = false;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        error = exception;
        loading = false;
      });
    }
  }

  Future<void> _openForm([MembershipPackageModel? package]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _MembershipPackageForm(
        repository: ref.read(masterDataRepositoryProvider),
        package: package,
      ),
    );
    if (!mounted || saved != true) return;
    await _load();
    if (mounted) {
      await AppFeedback.showSuccess(
        context,
        title: 'Paket Membership Tersimpan',
        message: 'Paket membership berhasil disimpan.',
      );
    }
  }

  Future<void> _deactivate(MembershipPackageModel package) async {
    final confirmed = await AppFeedback.confirm(
      context,
      title: 'Pindahkan paket ke Recycle Bin?',
      message: 'Paket dapat dipulihkan dari Recycle Bin.',
      confirmLabel: 'Pindahkan',
      destructive: true,
    );
    if (confirmed) {
      await ref
          .read(masterDataRepositoryProvider)
          .deactivatePackage(package.id);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TransactionToolbar(
            center: FilledButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah paket'),
            ),
            search: TextField(
              controller: searchController,
              decoration: const InputDecoration(
                labelText: 'Cari kode atau nama paket',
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
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Paket membership tidak dapat dimuat.'),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  )
                : _content(),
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

  Widget _content() {
    final items = result?.items ?? const <MembershipPackageModel>[];
    if (items.isEmpty)
      return Center(
        child: Text(
          searchController.text.trim().isEmpty ? 'Belum ada paket membership.' : 'Paket membership tidak ditemukan dengan pencarian yang dipilih.',
        ),
      );
    return Column(
      children: [
        Expanded(
          child: AppDataTable<MembershipPackageModel>(
            items: items,
            columns: [
              AppTableColumn(
                label: 'No.',
                width: 20,
                numeric: true,
                cell: (_, i) => Text(
                  '${(result!.meta.currentPage - 1) * result!.meta.perPage + i + 1}',
                ),
              ),
              AppTableColumn(
                label: 'Kode Paket',
                width: 100,
                cell: (item, _) => Text(item.code),
              ),
              AppTableColumn(
                label: 'Nama Paket',
                width: 200,
                cell: (item, _) => Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AppTableColumn(
                label: 'Durasi',
                width: 65,
                numeric: true,
                cell: (item, _) => Text('${item.duration} bulan'),
              ),
              AppTableColumn(
                label: 'Harga',
                width: 120,
                numeric: true,
                cell: (item, _) => Text(formatRupiah(item.price)),
              ),
              AppTableColumn(
                label: 'Status',
                width: 75,
                cell: (item, _) => AppStatusBadge(item.status),
              ),
              AppTableColumn(
                label: 'Aksi',
                width: 110,
                cell: (item, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Tooltip(
                      message: 'Edit',
                      child: IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 19),
                        onPressed: () => _openForm(item),
                      ),
                    ),
                    Tooltip(
                      message: 'Delete',
                      child: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 19,
                          color: Colors.redAccent,
                        ),
                        onPressed: () => _deactivate(item),
                      ),
                    ),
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
  }
}

class _MembershipPackageForm extends StatefulWidget {
  const _MembershipPackageForm({required this.repository, this.package});
  final MasterDataRepository repository;
  final MembershipPackageModel? package;

  @override
  State<_MembershipPackageForm> createState() => _MembershipPackageFormState();
}

class _MembershipPackageFormState extends State<_MembershipPackageForm> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController code;
  late final TextEditingController name;
  late final TextEditingController duration;
  late final TextEditingController price;
  late String status;
  bool saving = false;
  bool get editing => widget.package != null;

  @override
  void initState() {
    super.initState();
    final package = widget.package;
    code = TextEditingController(text: package?.code ?? '');
    name = TextEditingController(text: package?.name ?? '');
    duration = TextEditingController(
      text: package == null ? '' : '${package.duration}',
    );
    price = TextEditingController(text: package?.price ?? '');
    status = package?.status ?? 'aktif';
  }

  @override
  void dispose() {
    code.dispose();
    name.dispose();
    duration.dispose();
    price.dispose();
    super.dispose();
  }

  String? requiredText(String? value) =>
      value == null || value.trim().isEmpty ? 'Wajib diisi' : null;
  String? validDuration(String? value) {
    if (requiredText(value) != null) return 'Wajib diisi';
    final parsed = int.tryParse(value!.trim());
    return parsed == null || parsed < 1
        ? 'Durasi harus berupa bilangan bulat minimal 1 bulan.'
        : null;
  }

  String? validPrice(String? value) {
    if (requiredText(value) != null) return 'Wajib diisi';
    final parsed = double.tryParse(value!.trim());
    return parsed == null || parsed < 0
        ? 'Harga harus berupa angka nol atau lebih yang valid.'
        : null;
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    if (editing && widget.package!.status != status) {
      final confirmed =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Konfirmasi perubahan status'),
              content: const Text('Ubah status paket ini?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Konfirmasi'),
                ),
              ],
            ),
          ) ??
          false;
      if (!confirmed) return;
    }
    setState(() => saving = true);
    try {
      final payload = {
        'nama_paket_membership': name.text.trim(),
        'durasi': int.parse(duration.text),
        'harga': double.parse(price.text),
        'status_paket': status,
      };
      if (editing) {
        await widget.repository.updateMembershipPackage(
          widget.package!.id,
          payload,
        );
      } else {
        await widget.repository.createMembershipPackage(payload);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (exception) {
      if (mounted) {
        await AppFeedback.showException(
          context,
          title: 'Gagal Menyimpan Paket Membership',
          error: exception,
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('${editing ? 'Edit' : 'Tambah'} paket membership'),
    content: SizedBox(
      width: 480,
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (editing)
                TextFormField(
                  controller: code,
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Kode paket'),
                ),
              TextFormField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nama paket'),
                validator: requiredText,
              ),
              TextFormField(
                controller: duration,
                decoration: const InputDecoration(labelText: 'Durasi (bulan)'),
                keyboardType: TextInputType.number,
                validator: validDuration,
              ),
              TextFormField(
                controller: price,
                decoration: const InputDecoration(labelText: 'Harga'),
                keyboardType: TextInputType.number,
                validator: validPrice,
              ),
              DropdownButtonFormField<String>(
                value: status,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'aktif', child: Text('Aktif')),
                  DropdownMenuItem(value: 'nonaktif', child: Text('Nonaktif')),
                ],
                onChanged: (value) => setState(() => status = value!),
              ),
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
