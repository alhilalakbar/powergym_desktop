// ignore_for_file: curly_braces_in_flow_control_structures, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/navigation/app_navigation.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/data/repositories/master_data_repository.dart';
import 'package:powergym_desktop/features/master_data/presentation/pages/master_data_page.dart';

class MembersPage extends ConsumerStatefulWidget {
  const MembersPage({super.key});
  @override
  ConsumerState<MembersPage> createState() => _MembersPageState();
}

class _MembersPageState extends ConsumerState<MembersPage> {
  final searchController = TextEditingController();
  int page = 1;
  bool loading = true;
  Object? error;
  PageResult<MemberModel>? result;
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
          .members(page: page, search: searchController.text);
      if (!mounted) return;
      setState(() {
        result = data;
        loading = false;
      });
    } catch (e) {
      if (mounted)
        setState(() {
          error = e;
          loading = false;
        });
    }
  }

  Future<void> _openForm([MemberModel? member]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _MemberForm(
        repository: ref.read(masterDataRepositoryProvider),
        member: member,
      ),
    );
    if (saved == true && mounted) {
      await _load();
      if (mounted)
        await AppFeedback.showSuccess(
          context,
          title: 'Member Tersimpan',
          message: 'Member berhasil disimpan.',
        );
    }
  }

  Future<void> _deactivate(MemberModel member) async {
    if (ref.read(authControllerProvider).user?.navigationRole ==
        NavigationRole.kasir)
      return;
    final confirmed = await AppFeedback.confirm(
      context,
      title: 'Pindahkan member ke Recycle Bin?',
      message: 'Data member dapat dipulihkan dari Recycle Bin.',
      confirmLabel: 'Pindahkan',
      destructive: true,
    );
    if (confirmed) {
      await ref.read(masterDataRepositoryProvider).deactivateMember(member.id);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _toolbar(),
        const SizedBox(height: 16),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Member tidak dapat dimuat.'),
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

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => page = 1);
      _load();
    });
  }

  Widget _toolbar() {
    final isOwner =
        ref.watch(authControllerProvider).user?.navigationRole ==
        NavigationRole.owner;
    return TransactionToolbar(
      leading: IconButton(
        tooltip: 'Refresh',
        onPressed: loading ? null : _load,
        icon: const Icon(Icons.refresh),
      ),
      center: isOwner
          ? null
          : FilledButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah member'),
            ),
      search: TextField(
        controller: searchController,
        decoration: const InputDecoration(
          labelText: 'Cari kode atau nama member',
          prefixIcon: Icon(Icons.search),
          isDense: true,
        ),
        onChanged: _onSearchChanged,
      ),
    );
  }

  Widget _content() {
    final items = result?.items ?? const <MemberModel>[];
    if (items.isEmpty)
      return Center(
        child: Text(
          searchController.text.trim().isEmpty
              ? 'Belum ada member.'
              : 'Member tidak ditemukan.',
        ),
      );
    final role = ref.watch(authControllerProvider).user?.navigationRole;
    final isOwner = role == NavigationRole.owner;
    final isKasir = role == NavigationRole.kasir;
    return Column(
      children: [
        Expanded(
          child: AppDataTable<MemberModel>(
            items: items,
            columns: [
              AppTableColumn(
                label: 'No.',
                width: 42,
                numeric: true,
                cell: (_, i) => Text(
                  '${(result!.meta.currentPage - 1) * result!.meta.perPage + i + 1}',
                ),
              ),
              AppTableColumn(
                label: 'Kode Member',
                width: 145,
                cell: (item, _) => Text(item.code),
              ),
              AppTableColumn(
                label: 'Nama Member',
                width: 230,
                cell: (item, _) => Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AppTableColumn(
                label: 'Tanggal Daftar',
                width: 150,
                cell: (item, _) =>
                    Text(formatDisplayDate(item.registrationDate)),
              ),
              if (!isOwner)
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
                        message: isKasir
                            ? 'Kasir tidak memiliki akses untuk menonaktifkan member.'
                            : 'Pindahkan ke Recycle Bin',
                        child: IconButton(
                          icon: const Icon(Icons.delete_outline, size: 19),
                          onPressed: isKasir ? null : () => _deactivate(item),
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

class _MemberForm extends StatefulWidget {
  const _MemberForm({required this.repository, this.member});
  final MasterDataRepository repository;
  final MemberModel? member;
  @override
  State<_MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends State<_MemberForm> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController code, name;
  bool saving = false;
  bool get editing => widget.member != null;
  @override
  void initState() {
    super.initState();
    final m = widget.member;
    code = TextEditingController(text: m?.code ?? '');
    name = TextEditingController(text: m?.name ?? '');
  }

  @override
  void dispose() {
    code.dispose();
    name.dispose();
    super.dispose();
  }

  String? requiredText(String? value) =>
      value == null || value.trim().isEmpty ? 'Wajib diisi' : null;
  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final payload = {
        'nama_member': name.text.trim(),
        'status_member': editing ? widget.member!.status : 'aktif',
      };
      if (editing) {
        await widget.repository.updateMember(widget.member!.id, payload);
      } else {
        await widget.repository.createMember(payload);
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
          title: 'Gagal Menyimpan Member',
          message: message,
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('${editing ? 'Edit' : 'Tambah'} member'),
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
                  decoration: const InputDecoration(labelText: 'Kode member'),
                ),
              TextFormField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nama member'),
                validator: requiredText,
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
