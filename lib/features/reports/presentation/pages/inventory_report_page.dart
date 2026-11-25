part of './report_module_pages.dart';

class InventoryReportPage extends ConsumerStatefulWidget {
  const InventoryReportPage({super.key});
  @override
  ConsumerState<InventoryReportPage> createState() =>
      _InventoryReportPageState();
}

class _InventoryReportPageState extends ConsumerState<InventoryReportPage> {
  int page = 1;
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(inventoryReportProvider(page));
    return _ReportFrame(
      title: 'Laporan Persediaan',
      description: 'Snapshot kondisi persediaan saat ini berdasarkan batch yang masih tersisa. Bukan histori mutasi stok.',
      period: null,
      onPeriod: null,
      module: 'inventory',
      onRefresh: () => ref.invalidate(inventoryReportProvider(page)),
      refreshing: state.isLoading,
      child: state.when(
        loading: ReportLoadingView.new,
        error: (e, _) => ReportErrorView(
          onRetry: () => ref.invalidate(inventoryReportProvider(page)),
        ),
        data: _body,
      ),
    );
  }

  Widget _body(InventoryReportData data) => ListView(
    children: [
      _Cards(
        values: {
          'Jenis Produk': data.summary['total_products'],
          'Total Unit': data.summary['total_units'],
          'Stok Menipis': data.summary['low_stock_products'],
          'Stok Habis': data.summary['out_of_stock_products'],
          'Nilai Aset': formatRupiahValue(
            '${data.summary['asset_value'] ?? 0}',
          ),
        },
      ),
      const SizedBox(height: 24),
      const Text(
        'Rincian Stok',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      AppDataTable<Map<String, dynamic>>(
        items: data.rows,
        columns: [
          AppTableColumn(
            label: 'Produk',
            cell: (i, _) => Text('${i['nama_produk']}'),
          ),
          AppTableColumn(
            label: 'Kategori',
            cell: (i, _) => Text('${i['nama_kategori']}'),
          ),
          AppTableColumn(
            label: 'Stok',
            numeric: true,
            cell: (i, _) => Text('${i['stok']}'),
          ),
          AppTableColumn(
            label: 'Minimum',
            numeric: true,
            cell: (i, _) => Text('${i['stok_minimum']}'),
          ),
          AppTableColumn(
            label: 'Status',
            cell: (i, _) => Text(
              (i['stok'] ?? 0) == 0
                  ? 'Habis'
                  : ((i['stok'] ?? 0) < (i['stok_minimum'] ?? 0)
                        ? 'Menipis'
                        : 'Aman'),
            ),
          ),
        ],
      ),
      AppTablePagination(
        meta: data.meta,
        onPrevious: data.meta.currentPage > 1
            ? () => setState(() => page--)
            : null,
        onNext: data.meta.currentPage < data.meta.lastPage
            ? () => setState(() => page++)
            : null,
      ),
    ],
  );
}
