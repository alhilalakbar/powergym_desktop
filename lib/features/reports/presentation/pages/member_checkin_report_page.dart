part of './report_module_pages.dart';

class CheckinReportPage extends ConsumerStatefulWidget {
  const CheckinReportPage({super.key});
  @override
  ConsumerState<CheckinReportPage> createState() => _CheckinReportPageState();
}

class _CheckinReportPageState extends ConsumerState<CheckinReportPage> {
  ReportPeriod period = ReportPeriod.todayBusiness();
  int page = 1;
  int? memberId;
  int? operatorId;
  int? rfidId;
  MemberModel? selectedMember;
  UserModel? selectedOperator;
  RfidCardModel? selectedRfid;
  final rfidController = TextEditingController();
  final rfidFocusNode = FocusNode();
  bool resolvingRfid = false;
  Object? rfidError;

  @override
  void dispose() {
    rfidController.dispose();
    rfidFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = CheckinReportQuery(
      start: period.startQuery,
      end: period.endQuery,
      page: page,
      memberId: memberId,
      operatorId: operatorId,
      rfidId: rfidId,
    );
    final state = ref.watch(checkinReportProvider(query));
    return _ReportFrame(
      title: 'Laporan Check-in Member',
      description: 'Aktivitas check-in yang berhasil dicatat oleh sistem.',
      period: period,
      onPeriod: (p) => setState(() {
        period = p;
        page = 1;
      }),
      module: 'checkins',
      showHeader: false,
      exportMemberId: memberId,
      exportOperatorId: operatorId,
      exportRfidId: rfidId,
      onRefresh: () => ref.invalidate(checkinReportProvider(query)),
      refreshing: state.isLoading,
      child: state.when(
        loading: ReportLoadingView.new,
        error: (e, _) => ReportErrorView(
          onRetry: () => ref.invalidate(checkinReportProvider(query)),
        ),
        data: _body,
      ),
    );
  }

  Widget _body(CheckinReportData data) => ListView(
    children: [
      _CheckinFilterFields(
        member: selectedMember,
        operator: selectedOperator,
        rfid: selectedRfid,
        onMember: () async {
          final value = await showSelectionDialog<MemberModel>(
            context: context,
            source: CheckinMemberSource(
              ref.read(checkinMasterDataRepositoryProvider),
            ),
          );
          if (!mounted || value == null) return;
          setState(() {
            selectedMember = value;
            memberId = value.id;
            selectedRfid = null;
            rfidId = null;
            page = 1;
          });
        },
        onOperator: () async {
          final value = await showSelectionDialog<UserModel>(
            context: context,
            source: CheckinOperatorSource(
              ref.read(checkinUserRepositoryProvider),
            ),
          );
          if (!mounted || value == null) return;
          setState(() {
            selectedOperator = value;
            operatorId = value.id;
            page = 1;
          });
        },
        onRfid: () => _showRfidScanner(context),
        onClearMember: () => setState(() {
          selectedMember = null;
          memberId = null;
          selectedRfid = null;
          rfidId = null;
          page = 1;
        }),
        onClearOperator: () => setState(() {
          selectedOperator = null;
          operatorId = null;
          page = 1;
        }),
        onClearRfid: () => setState(() {
          selectedRfid = null;
          rfidId = null;
          page = 1;
        }),
        onReset: () => setState(() {
          memberId = null;
          operatorId = null;
          rfidId = null;
          selectedMember = null;
          selectedOperator = null;
          selectedRfid = null;
          page = 1;
        }),
      ),
      const SizedBox(height: 20),
      _Cards(
        values: {
          'Total Check-in': data.summary['total_checkins'],
          'Member Unik': data.summary['unique_members'],
          'Jam Teramai': data.busyHours.isEmpty
              ? '—'
              : '${data.busyHours.first['hour']}:00 (${data.busyHours.first['total']})',
        },
      ),
      const SizedBox(height: 20),
      const Text(
        'Tren Kunjungan Harian',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      if (data.daily.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Belum ada data tren pada periode ini.'),
        )
      else
        AppDataTable<Map<String, dynamic>>(
          items: data.daily,
          columns: [
            AppTableColumn(
              label: 'Tanggal',
              cell: (i, _) => Text(formatApiDate(i['period']?.toString())),
            ),
            AppTableColumn(
              label: 'Check-in',
              numeric: true,
              cell: (i, _) => Text('${i['total'] ?? 0}'),
            ),
          ],
        ),
      const SizedBox(height: 20),
      const Text(
        'Member Terbanyak Berkunjung',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      if (data.topMembers.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Belum ada data member pada periode ini.'),
        )
      else
        AppDataTable<Map<String, dynamic>>(
          items: data.topMembers,
          columns: [
            AppTableColumn(
              label: 'Member',
              cell: (i, _) => Text('${i['nama_member'] ?? '—'}'),
            ),
            AppTableColumn(
              label: 'Kode',
              cell: (i, _) => Text('${i['kode_member'] ?? '—'}'),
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
        'Riwayat Check-in',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      AppDataTable<Map<String, dynamic>>(
        items: data.rows,
        emptyMessage: 'Belum ada riwayat check-in pada periode ini.',
        columns: [
          AppTableColumn(
            label: 'Kode',
            cell: (i, _) => Text('${i['kode_member_checkins']}'),
          ),
          AppTableColumn(
            label: 'Member',
            cell: (i, _) => Text('${i['nama_member']}'),
          ),
          AppTableColumn(
            label: 'Waktu',
            cell: (i, _) =>
                Text(formatApiDateTime(i['tanggal_checkin']?.toString())),
          ),
          AppTableColumn(
            label: 'Operator',
            cell: (i, _) => Text('${i['nama_lengkap']}'),
          ),
          AppTableColumn(
            label: 'RFID',
            cell: (i, _) => Text('${i['uuid_kartu']}'),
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

  Future<void> _showRfidScanner(BuildContext context) async {
    rfidController.clear();
    rfidError = null;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Scan kartu RFID'),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Tempelkan kartu pada reader USB HID. UID akan diproses saat reader mengirim Enter.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: rfidController,
                  focusNode: rfidFocusNode,
                  autofocus: true,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Menunggu kartu RFID',
                    prefixIcon: Icon(Icons.nfc_outlined),
                  ),
                  onSubmitted: (_) async {
                    if (resolvingRfid) return;
                    setDialogState(() {
                      resolvingRfid = true;
                      rfidError = null;
                    });
                    try {
                      final uid = rfidController.text.trim();
                      if (uid.isEmpty) {
                        throw const FormatException('UID RFID kosong.');
                      }
                      final resolution = await ref
                          .read(checkinRfidResolverProvider)
                          .resolveMemberByRfid(uid);
                      if (selectedMember != null &&
                          selectedMember!.id != resolution.memberId) {
                        throw const FormatException(
                          'RFID tidak sesuai dengan member yang dipilih. Hapus filter Member atau gunakan kartu milik member tersebut.',
                        );
                      }
                      final card = RfidCardModel(
                        id: resolution.cardId,
                        memberId: resolution.memberId,
                        uid: resolution.uid,
                        issuedAt: null,
                        status: resolution.cardStatus,
                      );
                      if (!mounted) return;
                      setState(() {
                        selectedRfid = card;
                        rfidId = card.id;
                        final member = MemberModel(
                          id: resolution.memberId,
                          code: resolution.memberCode,
                          name: resolution.memberName,
                          registrationDate: resolution.registrationDate,
                          status: resolution.memberStatus,
                        );
                        selectedMember = member;
                        memberId = member.id;
                        page = 1;
                      });
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }
                    } catch (error) {
                      setDialogState(() {
                        resolvingRfid = false;
                        rfidError = error;
                      });
                    }
                  },
                ),
                if (resolvingRfid)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: LinearProgressIndicator(),
                  ),
                if (rfidError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      describeException(rfidError!),
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: resolvingRfid
                  ? null
                  : () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckinFilterFields extends StatefulWidget {
  const _CheckinFilterFields({
    required this.member,
    required this.operator,
    required this.rfid,
    required this.onMember,
    required this.onOperator,
    required this.onRfid,
    required this.onClearMember,
    required this.onClearOperator,
    required this.onClearRfid,
    required this.onReset,
  });
  final MemberModel? member;
  final UserModel? operator;
  final RfidCardModel? rfid;
  final VoidCallback onMember, onOperator;
  final VoidCallback? onRfid;
  final VoidCallback onClearMember, onClearOperator, onClearRfid;
  final VoidCallback onReset;
  @override
  State<_CheckinFilterFields> createState() => _CheckinFilterFieldsState();
}

class _CheckinFilterFieldsState extends State<_CheckinFilterFields> {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      _SelectionFilterButton(
        label: 'Member',
        value: widget.member == null
            ? null
            : '${widget.member!.name} (${widget.member!.code})',
        onPressed: widget.onMember,
        onClear: widget.member == null ? null : widget.onClearMember,
      ),
      _SelectionFilterButton(
        label: 'Operator/Kasir',
        value: widget.operator?.fullName,
        onPressed: widget.onOperator,
        onClear: widget.operator == null ? null : widget.onClearOperator,
      ),
      _SelectionFilterButton(
        label: 'RFID',
        value: widget.rfid?.uid,
        onPressed: widget.onRfid,
        onClear: widget.rfid == null ? null : widget.onClearRfid,
      ),
      OutlinedButton(onPressed: widget.onReset, child: const Text('Reset')),
    ],
  );
}

class _SelectionFilterButton extends StatelessWidget {
  const _SelectionFilterButton({
    required this.label,
    required this.value,
    required this.onPressed,
    required this.onClear,
  });
  final String label;
  final String? value;
  final VoidCallback? onPressed, onClear;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 230,
    child: OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.search),
      label: Row(
        children: [
          Expanded(
            child: Text(
              value ?? 'Pilih $label',
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onClear != null)
            IconButton(
              tooltip: 'Hapus pilihan',
              onPressed: onClear,
              icon: const Icon(Icons.clear, size: 18),
            ),
        ],
      ),
    ),
  );
}
