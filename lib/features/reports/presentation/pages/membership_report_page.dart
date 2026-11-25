part of './report_module_pages.dart';

class MembershipReportPage extends ConsumerStatefulWidget {
  const MembershipReportPage({super.key});
  @override
  ConsumerState<MembershipReportPage> createState() =>
      _MembershipReportPageState();
}

class _MembershipReportPageState extends ConsumerState<MembershipReportPage> {
  ReportPeriod period = ReportPeriod.todayBusiness();
  int page = 1;

  ReportQuery get query =>
      ReportQuery(start: period.startQuery, end: period.endQuery, page: page);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(membershipReportProvider(query));
    return _ReportFrame(
      title: 'Laporan Membership',
      description:
          'Ringkasan member, membership, dan pembayaran berdasarkan periode.',
      period: period,
      onPeriod: (p) => setState(() {
        period = p;
        page = 1;
      }),
      module: 'membership',
      onRefresh: () => ref.invalidate(membershipReportProvider(query)),
      refreshing: state.isLoading,
      child: state.when(
        loading: ReportLoadingView.new,
        error: (e, _) => ReportErrorView(
          onRetry: () => ref.invalidate(membershipReportProvider(query)),
        ),
        data: (data) => _membershipBody(data),
      ),
    );
  }

  Widget _membershipBody(MembershipReportData data) => ListView(
    children: [
      _Cards(
        values: {
          'Total Member': data.summary['total_members'],
          'Member Aktif': data.summary['active_members'],
          'Membership Kedaluwarsa': data.summary['expired_memberships'],
          'Member Baru': data.summary['new_members'],
          'Perpanjangan': data.summary['renewals'],
          'Pendapatan Membership': formatRupiahValue(
            '${data.summary['membership_revenue'] ?? 0}',
          ),
        },
      ),
      const SizedBox(height: 24),
      const Text(
        'Distribusi Paket',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      AppDataTable<Map<String, dynamic>>(
        items: data.distribution,
        columns: [
          AppTableColumn(
            label: 'Paket',
            cell: (i, _) => Text('${i['nama_paket_membership'] ?? '—'}'),
          ),
          AppTableColumn(
            label: 'Jumlah',
            numeric: true,
            cell: (i, _) => Text('${i['total'] ?? 0}'),
          ),
        ],
      ),
      const SizedBox(height: 24),
      const Text(
        'Riwayat Membership',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      AppDataTable<Map<String, dynamic>>(
        items: data.transactions,
        columns: [
          AppTableColumn(
            label: 'Member',
            cell: (i, _) => Text('${i['nama_member'] ?? '—'}'),
          ),
          AppTableColumn(
            label: 'Paket',
            cell: (i, _) => Text('${i['nama_paket_membership'] ?? '—'}'),
          ),
          AppTableColumn(
            label: 'Mulai',
            cell: (i, _) => Text(formatApiDate(i['tanggal_mulai']?.toString())),
          ),
          AppTableColumn(
            label: 'Status',
            cell: (i, _) => Text(_status(i['status_membership'])),
          ),
          AppTableColumn(
            label: 'Pembayaran',
            numeric: true,
            cell: (i, _) => Text(
              i['jumlah_pembayaran'] == null
                  ? '—'
                  : formatRupiahValue('${i['jumlah_pembayaran']}'),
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
