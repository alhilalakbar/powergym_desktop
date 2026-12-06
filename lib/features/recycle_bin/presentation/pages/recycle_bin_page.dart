// ignore_for_file: curly_braces_in_flow_control_structures, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';

import 'package:powergym_desktop/features/master_data/presentation/pages/master_data_page.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';

class RecycleBinPage extends ConsumerStatefulWidget {
  const RecycleBinPage({super.key});
  @override
  ConsumerState<RecycleBinPage> createState() => _RecycleBinPageState();
}

class _RecycleBinPageState extends ConsumerState<RecycleBinPage> {
  final search = TextEditingController();
  String? type;
  bool loading = true;
  Object? error;
  List<Map<String, dynamic>> items = [];
  int page = 1;
  PaginationMeta? meta;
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
      final result = await ref
          .read(masterDataRepositoryProvider)
          .recycleBin(type: type, page: page, search: search.text);
      if (!mounted) return;
      setState(() {
        items = result.items;
        meta = result.meta;
        loading = false;
      });
    } catch (exception) {
      if (mounted)
        setState(() {
          error = exception;
          loading = false;
        });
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
            leading: IconButton(
              tooltip: 'Refresh',
              onPressed: loading ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
            filters: [
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String?>(
                  value: type,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Jenis data'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Semua jenis')),
                    DropdownMenuItem(
                      value: 'kategori',
                      child: Text('Kategori'),
                    ),
                    DropdownMenuItem(value: 'produk', child: Text('Produk')),
                    DropdownMenuItem(
                      value: 'supplier',
                      child: Text('Supplier'),
                    ),
                    DropdownMenuItem(value: 'paket', child: Text('Paket')),
                    DropdownMenuItem(value: 'member', child: Text('Member')),
                  ],
                  onChanged: (value) {
                    type = value;
                    page = 1;
                    _load();
                  },
                ),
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
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Recycle Bin tidak dapat dimuat.'),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  )
                : items.isEmpty
                ? Center(
                    child: Text(
                      search.text.trim().isEmpty
                          ? 'Belum ada data di Recycle Bin.'
                          : 'Data tidak ditemukan dengan pencarian atau filter yang dipilih.',
                    ),
                  )
                : AppDataTable<Map<String, dynamic>>(
                    items: items,
                    columns: [
                      AppTableColumn(
                        label: 'No.',
                        width: 30,
                        numeric: true,
                        cell: (_, i) => Text(
                          '${(page - 1) * (meta?.perPage ?? 20) + i + 1}',
                        ),
                      ),
                      AppTableColumn(
                        label: 'Jenis Data',
                        width: 75,
                        cell: (row, _) =>
                            Text(_typeLabel(row['type'] as String)),
                      ),
                      AppTableColumn(
                        label: 'Kode',
                        width: 90,
                        cell: (row, _) =>
                            Text(_data(row)['code']?.toString() ?? '-'),
                      ),
                      AppTableColumn(
                        label: 'Nama',
                        width: 170,
                        cell: (row, _) => Text(
                          _data(row)['name']?.toString() ?? '-',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      AppTableColumn(
                        label: 'Status',
                        width: 105,
                        cell: (_, _) => const AppStatusBadge('nonaktif'),
                      ),
                      AppTableColumn(
                        label: 'Aksi',
                        width: 80,
                        cell: (row, _) => IconButton(
                          tooltip: 'Pulihkan data',
                          onPressed: () => _restore(
                            row['type'] as String,
                            _data(row)['id'] as int,
                          ),
                          icon: const Icon(
                            Icons.restore,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          if (meta != null)
            AppTablePagination(
              meta: meta!,
              onPrevious: meta!.currentPage > 1
                  ? () {
                      page--;
                      _load();
                    }
                  : null,
              onNext: meta!.currentPage < meta!.lastPage
                  ? () {
                      page++;
                      _load();
                    }
                  : null,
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

  Future<void> _restore(String dataType, int id) async {
    final confirmed = await AppFeedback.confirm(
      context,
      title: 'Pulihkan data?',
      message: 'Data akan dikembalikan ke daftar aktif.',
      confirmLabel: 'Pulihkan',
    );
    if (confirmed) {
      await ref.read(masterDataRepositoryProvider).restore(dataType, id);
      await _load();
    }
  }

  Map<String, dynamic> _data(Map<String, dynamic> row) =>
      (row['data'] as Map?)?.cast<String, dynamic>() ?? row;

  String _typeLabel(String type) => switch (type) {
    'kategori' => 'Kategori',
    'produk' => 'Produk',
    'supplier' => 'Supplier',
    'paket' => 'Paket Membership',
    'member' => 'Member',
    _ => type,
  };
}
