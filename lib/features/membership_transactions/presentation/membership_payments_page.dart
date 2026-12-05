import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/exceptions/app_exception.dart';
import '../../../core/formatters/currency_formatter.dart';
import '../../../core/formatters/date_time_formatter.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../../../shared/widgets/feedback_dialog.dart';
import '../../../shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/features/master_data/data/master_data_models.dart';
import '../../master_data/presentation/master_data_page.dart';
import '../../master_data/presentation/selection/selection_providers.dart';
import '../../../shared/selection/selection_field.dart';
import '../data/membership_transaction_models.dart';
import 'membership_transaction_providers.dart';

class MembershipPaymentsPage extends ConsumerStatefulWidget {
  const MembershipPaymentsPage({super.key});

  @override
  ConsumerState<MembershipPaymentsPage> createState() =>
      _MembershipPaymentsPageState();
}

class _MembershipPaymentsPageState
    extends ConsumerState<MembershipPaymentsPage> {
  int page = 1;
  String? status;
  String? method;
  String lifecycle = 'berjalan';
  String search = '';
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  MembershipPaymentListFilter get filter => MembershipPaymentListFilter(
    page: page,
    status: status,
    method: method,
    search: search.isEmpty ? null : search,
    lifecycle: lifecycle,
  );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(membershipPaymentListProvider(filter));
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _pageHeader(context),
          const SizedBox(height: AppSpacing.lg),
          _tableToolbar(),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _ErrorState(
                error: error,
                retry: () =>
                    ref.invalidate(membershipPaymentListProvider(filter)),
              ),
              data: (result) => _body(context, result),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pageHeader(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kelola pembuatan dan verifikasi pembayaran membership member.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
      FilledButton.icon(
        onPressed: () => _createTransaction(context),
        icon: const Icon(Icons.add),
        label: const Text('Buat Transaksi'),
      ),
    ],
  );

  Widget _tableToolbar() => TransactionToolbar(
    leading: SizedBox(
      width: 310,
      child: SegmentedButton<String>(
        segments: const [
          ButtonSegment(
            value: 'berjalan',
            label: Text('Berjalan', softWrap: false),
          ),
          ButtonSegment(
            value: 'riwayat',
            label: Text('Riwayat', softWrap: false),
          ),
          ButtonSegment(value: 'semua', label: Text('Semua', softWrap: false)),
        ],
        selected: {lifecycle},
        onSelectionChanged: (value) => setState(() {
          lifecycle = value.first;
          status = null;
          page = 1;
        }),
      ),
    ),
    filters: [
      SizedBox(
        width: 150,
        child: _filter(
          label: 'Metode',
          value: method,
          items: const {'tunai': 'Tunai', 'qris': 'QRIS'},
          onChanged: (value) => setState(() {
            method = value;
            page = 1;
          }),
        ),
      ),
      SizedBox(
        width: 170,
        child: _filter(
          label: 'Status pembayaran',
          value: status,
          items: const {
            'pending': 'Pending',
            'berhasil': 'Berhasil',
            'dibatalkan': 'Dibatalkan',
          },
          onChanged: (value) => setState(() {
            status = value;
            page = 1;
          }),
        ),
      ),
    ],
    search: TextField(
      decoration: const InputDecoration(
        labelText: 'Cari pembayaran',
        hintText: 'Kode pembayaran atau nama member',
        prefixIcon: Icon(Icons.search),
        isDense: true,
      ),
      onChanged: _onSearchChanged,
    ),
  );

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        search = value.trim();
        page = 1;
      });
    });
  }

  Widget _filter({
    required String label,
    required String? value,
    required Map<String, String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('Semua')),
        ...items.entries.map(
          (entry) => DropdownMenuItem<String?>(
            value: entry.key,
            child: Text(entry.value),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _body(
    BuildContext context,
    PageResult<MembershipPaymentModel> result,
  ) {
    if (result.items.isEmpty) {
      final hasCriteria =
          search.isNotEmpty ||
          status != null ||
          method != null ||
          lifecycle != 'semua';
      return Center(
        child: Text(
          hasCriteria
              ? 'Tidak ada pembayaran yang cocok dengan pencarian atau filter.'
              : 'Belum ada pembayaran membership. Transaksi akan muncul setelah dibuat.',
          textAlign: TextAlign.center,
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: AppDataTable<MembershipPaymentModel>(
            items: result.items,
            columns: [
              AppTableColumn(
                label: 'Kode pembayaran',
                width: 190,
                cell: (item, _) => Text(
                  item.code,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              AppTableColumn(
                label: 'Member',
                width: 210,
                cell: (item, _) => Text(
                  item.membership?.member?.name ??
                      'Member #${item.membership?.memberId ?? item.membershipId}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AppTableColumn(
                label: 'Paket',
                width: 190,
                cell: (item, _) => Text(
                  item.membership?.package?.name ?? 'Paket tidak dimuat',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AppTableColumn(
                label: 'Tanggal pembayaran',
                width: 210,
                cell: (item, _) => Text(formatApiDateTime(item.paymentDate)),
              ),
              AppTableColumn(
                label: 'Jumlah',
                width: 150,
                numeric: true,
                cell: (item, _) => Text(
                  formatRupiahValue(item.amount),
                  textAlign: TextAlign.right,
                ),
              ),
              AppTableColumn(
                label: 'Metode',
                width: 100,
                cell: (item, _) => Text(item.method.toUpperCase()),
              ),
              AppTableColumn(
                label: 'Status',
                width: 120,
                cell: (item, _) => AppStatusBadge(
                  item.status ?? '—',
                  variant: AppStatusBadgeVariant.payment,
                ),
              ),
              AppTableColumn(
                label: 'Aksi',
                width: 90,
                cell: (item, _) => IconButton(
                  tooltip: 'Detail',
                  icon: const Icon(Icons.visibility_outlined),
                  onPressed: () => _showDetail(context, item.id),
                ),
              ),
            ],
          ),
        ),
        AppTablePagination(
          meta: result.meta,
          onPrevious: result.meta.currentPage > 1
              ? () => setState(() => page--)
              : null,
          onNext: result.meta.currentPage < result.meta.lastPage
              ? () => setState(() => page++)
              : null,
        ),
      ],
    );
  }

  Future<void> _createTransaction(BuildContext context) async {
    final result = await showDialog<MembershipPaymentModel>(
      context: context,
      builder: (_) => const _CreateMembershipPaymentDialog(),
    );
    if (!context.mounted || result == null) return;
    ref.invalidate(membershipPaymentListProvider(filter));
    await AppFeedback.showSuccess(
      context,
      title: 'Pembayaran Berhasil',
      message: 'Pembayaran ${result.code} berhasil dibuat.',
    );
  }

  Future<void> _showDetail(BuildContext context, int id) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _PaymentDetailDialog(paymentId: id),
    );
    if (context.mounted) ref.invalidate(membershipPaymentListProvider(filter));
  }
}

class _CreateMembershipPaymentDialog extends ConsumerStatefulWidget {
  const _CreateMembershipPaymentDialog();

  @override
  ConsumerState<_CreateMembershipPaymentDialog> createState() =>
      _CreateMembershipPaymentDialogState();
}

class _CreateMembershipPaymentDialogState
    extends ConsumerState<_CreateMembershipPaymentDialog> {
  final formKey = GlobalKey<FormState>();
  int? memberId;
  int? packageId;
  MemberModel? selectedMember;
  MembershipPackageModel? selectedPackage;
  MembershipModel? createdMembership;
  bool saving = false;
  String method = 'tunai';
  Object? error;
  final rfidController = TextEditingController();
  final pendingRfidUids = <String>{};
  int rfidGeneration = 0;
  bool selectionValid = false;
  RfidSelectionSource selectionSource = RfidSelectionSource.none;
  Object? rfidError;

  @override
  void dispose() {
    rfidGeneration++;
    rfidController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final memberSource = ref.read(memberSelectionDataSourceProvider);
    final packageSource = ref.read(
      membershipPackageSelectionDataSourceProvider,
    );
    return AlertDialog(
      title: const Text('Buat Transaksi Membership'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: formKey,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 560),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectionField<MemberModel>(
                    label: 'Member',
                    source: memberSource,
                    value: selectedMember,
                    enabled: !saving && createdMembership == null,
                    onChanged: (value) => setState(() {
                      rfidGeneration++;
                      selectedMember = value;
                      memberId = value?.id;
                      selectionSource = value == null
                          ? RfidSelectionSource.none
                          : RfidSelectionSource.manual;
                      selectionValid = value != null;
                      rfidError = null;
                    }),
                    validator: (value) =>
                        value == null ? 'Pilih member.' : null,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: rfidController,
                    enabled: !saving && createdMembership == null,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: 'UUID kartu RFID (opsional)',
                      hintText: 'Ketik atau scan kartu RFID',
                      prefixIcon: const Icon(Icons.nfc_outlined),
                      suffixIcon: pendingRfidUids.isEmpty
                          ? null
                          : const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                    ),
                    onChanged: (_) => setState(() => rfidError = null),
                    onSubmitted: (_) => _resolveRfid(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: saving || createdMembership != null
                            ? null
                            : _resolveRfid,
                        icon: const Icon(Icons.search),
                        label: const Text('Cari Member'),
                      ),
                      if (selectionSource == RfidSelectionSource.rfid &&
                          selectedMember != null) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'RFID: ${selectedMember!.code} — ${selectedMember!.name}',
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (rfidError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        describeException(rfidError!),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  SelectionField<MembershipPackageModel>(
                    label: 'Paket membership aktif',
                    source: packageSource,
                    value: selectedPackage,
                    enabled: !saving && createdMembership == null,
                    onChanged: (value) => setState(() {
                      selectedPackage = value;
                      packageId = value?.id;
                    }),
                    validator: (value) => value == null ? 'Pilih paket.' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: method,
                    decoration: const InputDecoration(
                      labelText: 'Metode pembayaran',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'tunai', child: Text('Tunai')),
                      DropdownMenuItem(value: 'qris', child: Text('QRIS')),
                    ],
                    onChanged: saving || createdMembership != null
                        ? null
                        : (value) => setState(() => method = value!),
                  ),
                  if (createdMembership != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        'Membership #${createdMembership!.id} sudah dibuat. Pembayaran belum berhasil dibuat; ulangi pembuatan pembayaran dari detail membership bila diperlukan.',
                      ),
                    ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(describeException(error!)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
        FilledButton(
          onPressed: saving ? null : _submit,
          child: saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  createdMembership == null
                      ? 'Buat transaksi'
                      : 'Ulangi pembayaran',
                ),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (createdMembership == null && !formKey.currentState!.validate()) return;
    if (createdMembership == null && !selectionValid) {
      setState(() {
        error = const ValidationException(
          message: 'Pilih member secara manual atau gunakan RFID yang valid.',
        );
      });
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final controller = ref.read(
        membershipTransactionMutationProvider.notifier,
      );
      final membership =
          createdMembership ??
          await controller.createMembership(
            memberId: memberId!,
            packageId: packageId!,
          );
      createdMembership = membership;
      final payment = await controller.createPayment(
        membershipId: membership.id,
        method: method,
      );
      if (mounted) Navigator.pop(context, payment);
    } catch (exception) {
      if (mounted) setState(() => error = exception);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _resolveRfid() async {
    final uid = rfidController.text.trim();
    if (uid.isEmpty || createdMembership != null || saving) return;
    if (pendingRfidUids.contains(uid)) return;

    final requestGeneration = ++rfidGeneration;
    final sourceBeforeRequest = selectionSource;
    if (sourceBeforeRequest == RfidSelectionSource.rfid) {
      setState(() => selectionValid = false);
    }
    pendingRfidUids.add(uid);
    if (mounted) setState(() => rfidError = null);

    try {
      final resolution = await ref
          .read(membershipTransactionRepositoryProvider)
          .resolveMemberByRfid(uid);
      if (!mounted || requestGeneration != rfidGeneration) return;
      if (rfidController.text.trim() != uid) return;
      setState(() {
        selectedMember = MemberModel(
          id: resolution.memberId,
          code: resolution.memberCode,
          name: resolution.memberName,
          registrationDate: resolution.registrationDate,
          status: resolution.memberStatus,
        );
        memberId = resolution.memberId;
        selectionSource = RfidSelectionSource.rfid;
        selectionValid = true;
        rfidError = null;
        error = null;
      });
    } catch (exception) {
      if (!mounted || requestGeneration != rfidGeneration) return;
      if (rfidController.text.trim() != uid) return;
      setState(() {
        rfidError = exception;
        if (sourceBeforeRequest == RfidSelectionSource.rfid) {
          selectionValid = false;
        }
      });
    } finally {
      pendingRfidUids.remove(uid);
      if (mounted) setState(() {});
    }
  }
}

enum RfidSelectionSource { none, manual, rfid }

class _PaymentDetailDialog extends ConsumerStatefulWidget {
  const _PaymentDetailDialog({required this.paymentId});
  final int paymentId;

  @override
  ConsumerState<_PaymentDetailDialog> createState() =>
      _PaymentDetailDialogState();
}

class _PaymentDetailDialogState extends ConsumerState<_PaymentDetailDialog> {
  MembershipPaymentModel? payment;
  MembershipModel? membership;
  Object? error;
  bool loading = true;
  bool actionBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final repository = ref.read(membershipTransactionRepositoryProvider);
      final value = await repository.payment(widget.paymentId);
      final membershipValue = await repository.membership(value.membershipId);
      if (!mounted) return;
      setState(() {
        payment = value;
        membership = membershipValue;
        loading = false;
      });
    } catch (exception) {
      if (mounted) {
        setState(() {
          error = exception;
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(payment == null ? 'Detail pembayaran' : payment!.code),
    content: SizedBox(
      width: 560,
      child: loading
          ? const SizedBox(
              height: 160,
              child: Center(child: CircularProgressIndicator()),
            )
          : error != null
          ? _ErrorState(error: error!, retry: _load)
          : _content(),
    ),
    actions: [
      if (payment != null && payment!.status == 'pending') ...[
        if (payment!.method == 'qris')
          OutlinedButton.icon(
            onPressed: actionBusy ? null : _uploadProof,
            icon: const Icon(Icons.upload_file_outlined),
            label: Text(
              payment!.proofAvailable ? 'Ganti bukti' : 'Upload bukti',
            ),
          ),
        if (payment!.method == 'qris' && payment!.proofAvailable)
          FilledButton(
            onPressed: actionBusy ? null : _confirm,
            child: const Text('Konfirmasi'),
          ),
        if (payment!.method == 'tunai')
          FilledButton(
            onPressed: actionBusy ? null : _confirm,
            child: const Text('Konfirmasi tunai'),
          ),
        TextButton(
          onPressed: actionBusy ? null : _cancel,
          child: const Text('Batalkan'),
        ),
      ],
      TextButton(
        onPressed: actionBusy ? null : () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  );

  Widget _content() => ListView(
    shrinkWrap: true,
    children: [
      _line(
        'Member',
        membership?.member?.name ?? 'Member #${payment!.membershipId}',
      ),
      _line('Kode member', membership?.member?.code ?? '—'),
      _line('Paket', membership?.package?.name ?? 'Paket tidak tersedia'),
      _line('Nominal', formatRupiahValue(payment!.amount)),
      _line('Metode', payment!.method.toUpperCase()),
      _line('Status', payment!.status ?? '—'),
      _line('Tanggal pembayaran', formatApiDateTime(payment!.paymentDate)),
      _line('Waktu berhasil', formatApiDateTime(payment!.successfulAt)),
      _line(
        'Bukti pembayaran',
        payment!.proofAvailable ? 'Tersedia' : 'Belum tersedia',
      ),
      if (membership != null) ...[
        const Divider(),
        _line('Status membership', membership!.status ?? '—'),
        _line(
          'Periode',
          '${membership!.startDate ?? '—'} s/d ${membership!.endDate ?? '—'}',
        ),
      ],
    ],
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 170, child: Text(label)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Future<void> _uploadProof() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
    );
    final path = result.isEmpty ? null : result.first.path;
    if (path == null) return;
    if (await File(path).length() > 5 * 1024 * 1024) {
      if (mounted) {
        setState(
          () => error = const ApiException('Ukuran bukti maksimal 5 MB.'),
        );
      }
      return;
    }
    if (!mounted) return;
    final filename = path.split(Platform.pathSeparator).last;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Unggah bukti pembayaran'),
        content: Text(filename),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Unggah'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runAction(() async {
      payment = await ref
          .read(membershipTransactionMutationProvider.notifier)
          .uploadProof(widget.paymentId, filePath: path);
    });
  }

  Future<void> _confirm() async {
    await _runAction(() async {
      payment = await ref
          .read(membershipTransactionMutationProvider.notifier)
          .confirmPayment(widget.paymentId);
    });
  }

  Future<void> _cancel() async {
    await _runAction(() async {
      payment = await ref
          .read(membershipTransactionMutationProvider.notifier)
          .cancelPayment(widget.paymentId);
    });
  }

  Future<void> _runAction(Future<void> Function() action) async {
    setState(() {
      actionBusy = true;
      error = null;
    });
    try {
      await action();
      if (mounted) {
        await AppFeedback.showSuccess(
          context,
          title: 'Transaksi Diperbarui',
          message: 'Transaksi berhasil diperbarui.',
        );
      }
    } catch (exception) {
      if (mounted) setState(() => error = exception);
    } finally {
      if (mounted) setState(() => actionBusy = false);
    }
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.retry});
  final Object error;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          error is AppException
              ? (error as AppException).userMessage
              : 'Gagal memuat data.',
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: retry, child: const Text('Coba lagi')),
      ],
    ),
  );
}

final masterDataMembersProvider = FutureProvider.autoDispose
    .family<PageResult<MemberModel>, int>((ref, page) {
      return ref.watch(masterDataRepositoryProvider).members(page: page);
    });
