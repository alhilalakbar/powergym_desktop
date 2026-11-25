import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/core/theme/app_spacing.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/presentation/pages/master_data_page.dart';
import 'package:powergym_desktop/features/master_data/presentation/selection/selection_providers.dart';
import 'package:powergym_desktop/shared/selection/selection_field.dart';
import 'package:powergym_desktop/features/membership_transactions/data/models/membership_transaction_models.dart';
import 'package:powergym_desktop/features/membership_transactions/presentation/providers/membership_transaction_providers.dart';
import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/shared/receipts/transaction_print_service.dart';
import 'package:powergym_desktop/shared/receipts/transaction_receipt_document.dart';
import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';
import 'package:powergym_desktop/shared/receipts/receipt_esc_pos_renderer.dart';

import 'package:pdfrx/pdfrx.dart';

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
          _tableToolbar(loading: state.isLoading),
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
    ],
  );

  Widget _tableToolbar({required bool loading}) => TransactionToolbar(
    leading: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: loading
              ? null
              : () => ref.invalidate(membershipPaymentListProvider(filter)),
          icon: const Icon(Icons.refresh),
        ),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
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
              ButtonSegment(
                value: 'semua',
                label: Text('Semua', softWrap: false),
              ),
            ],
            selected: {lifecycle},
            onSelectionChanged: (value) => setState(() {
              lifecycle = value.first;
              status = null;
              page = 1;
            }),
          ),
        ),
      ],
    ),
    center: FilledButton.icon(
      onPressed: loading ? null : () => _createTransaction(context),
      icon: const Icon(Icons.add),
      label: const Text('Buat Transaksi'),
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
                cell: (item, _) =>
                    Text(item.method == 'qris' ? 'QRIS' : 'Tunai'),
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
                width: 220,
                cell: (item, _) => Wrap(
                  spacing: 2,
                  children: [
                    if (item.proofAvailable)
                      IconButton(
                        tooltip: 'Lihat bukti pembayaran',
                        icon: const Icon(Icons.image_outlined),
                        onPressed: () => _showProof(context, item),
                      ),
                    if (item.status == 'berhasil')
                      IconButton(
                        tooltip: 'Cetak struk',
                        icon: const Icon(Icons.print_outlined),
                        onPressed: () => _printPayment(context, item),
                      ),
                    IconButton(
                      tooltip: 'Detail',
                      icon: const Icon(Icons.visibility_outlined),
                      onPressed: () => _showDetail(context, item.id),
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

  Future<void> _showProof(
    BuildContext context,
    MembershipPaymentModel item,
  ) async {
    try {
      final proof = await ref
          .read(membershipTransactionRepositoryProvider)
          .paymentProof(item.id);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) =>
            _MembershipBinaryDialog(document: proof, code: item.code),
      );
    } catch (error) {
      if (context.mounted) {
        await AppFeedback.showException(
          context,
          title: 'Bukti Pembayaran Gagal Dibuka',
          error: error,
        );
      }
    }
  }

  Future<void> _printPayment(
    BuildContext context,
    MembershipPaymentModel item,
  ) async {
    try {
      final repository = ref.read(membershipTransactionRepositoryProvider);
      final payment = await repository.payment(item.id);
      final membership = await repository.membership(payment.membershipId);
      final completePayment = MembershipPaymentModel(
        id: payment.id,
        membershipId: payment.membershipId,
        userId: payment.userId,
        code: payment.code,
        paymentDate: payment.paymentDate,
        amount: payment.amount,
        method: payment.method,
        status: payment.status,
        successfulAt: payment.successfulAt,
        proofAvailable: payment.proofAvailable,
        membership: membership,
      );
      final receiptData = receiptDataFromMembershipPayment(completePayment);
      final result = await TransactionPrintService.printEscPosReceipt(
        ReceiptEscPosRenderer.render(receiptData),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message ?? result.status.name)),
        );
      }
    } catch (error) {
      if (context.mounted) {
        await AppFeedback.showException(
          context,
          title: 'Cetak Struk Gagal',
          error: error,
        );
      }
    }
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
  final rfidFocusNode = FocusNode();
  final pendingRfidUids = <String>{};
  int rfidGeneration = 0;
  bool selectionValid = false;
  RfidSelectionSource selectionSource = RfidSelectionSource.none;
  Object? rfidError;

  @override
  void dispose() {
    rfidGeneration++;
    rfidController.dispose();
    rfidFocusNode.dispose();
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

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Input tersembunyi untuk menangkap ketikan USB RFID Reader.
                      Offstage(
                        child: SizedBox(
                          width: 1,
                          height: 1,
                          child: TextField(
                            controller: rfidController,
                            focusNode: rfidFocusNode,
                            autofocus: true,
                            enabled: !saving && createdMembership == null,
                            textInputAction: TextInputAction.search,
                            onChanged: (_) => setState(() => rfidError = null),
                            onSubmitted: (_) => _resolveRfid(),
                          ),
                        ),
                      ),

                      // Panel pemindaian RFID yang terlihat.
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => rfidFocusNode.requestFocus(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 28,
                            horizontal: 20,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: rfidError != null
                                  ? Theme.of(context).colorScheme.error
                                  : Theme.of(context)
                                        .colorScheme
                                        .outlineVariant,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.nfc,
                                size: 48,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Pemindaian Kartu RFID',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                pendingRfidUids.isNotEmpty
                                    ? 'Sedang membaca kartu...'
                                    : 'Tempelkan kartu pada RFID Reader',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 14),
                              if (pendingRfidUids.isNotEmpty)
                                const CircularProgressIndicator()
                              else
                                const Icon(
                                  Icons.contactless_outlined,
                                  size: 28,
                                ),
                              if (selectionSource == RfidSelectionSource.rfid &&
                                  selectedMember != null) ...[
                                const SizedBox(height: 12),
                                Text(
                                  'Member ditemukan: ${selectedMember!.name}',
                                  style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                              if (rfidError != null) ...[
                                const SizedBox(height: 12),
                                Text(
                                  describeException(rfidError!),
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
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
        selectedMember = null;
        memberId = null;
        selectionSource = RfidSelectionSource.none;
        selectionValid = false;
        rfidError = exception;
        error = null;
      });
    } finally {
      pendingRfidUids.remove(uid);
      if (mounted) {
        setState(() {});
        rfidFocusNode.requestFocus();
      }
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
      if (payment != null)
        OutlinedButton.icon(
          onPressed: actionBusy ? null : _showReceipt,
          icon: const Icon(Icons.receipt_long_outlined),
          label: const Text('Lihat Nota'),
        ),
      if (payment?.proofAvailable == true)
        OutlinedButton.icon(
          onPressed: actionBusy ? null : _showProof,
          icon: const Icon(Icons.image_outlined),
          label: const Text('Lihat Bukti Pembayaran'),
        ),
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
      _line('Metode', payment!.method == 'qris' ? 'QRIS' : 'Tunai'),
      _badgeLine(
        'Status',
        payment!.status ?? '—',
        AppStatusBadgeVariant.payment,
      ),
      _line('Tanggal pembayaran', formatApiDateTime(payment!.paymentDate)),
      _line('Waktu berhasil', formatApiDateTime(payment!.successfulAt)),
      _line(
        'Bukti pembayaran',
        payment!.proofAvailable ? 'Tersedia' : 'Belum tersedia',
      ),
      if (membership != null) ...[
        const Divider(),
        _badgeLine(
          'Status membership',
          membership!.status ?? '—',
          AppStatusBadgeVariant.masterData,
        ),
        _line('Periode', _membershipPeriodLabel(membership!)),
      ],
    ],
  );

  Future<void> _showReceipt() async {
    final receiptData = receiptDataFromMembershipPayment(payment!);
    final document = await TransactionReceiptDocument.fromReceiptData(
      receiptData,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _MembershipReceiptDialog(
        document: document,
        receiptData: receiptData,
        code: payment!.code,
      ),
    );
  }

  Future<void> _showProof() async {
    final proof = await ref
        .read(membershipTransactionRepositoryProvider)
        .paymentProof(payment!.id);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) =>
          _MembershipBinaryDialog(document: proof, code: payment!.code),
    );
  }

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

  Widget _badgeLine(
    String label,
    String value,
    AppStatusBadgeVariant variant,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(width: 170, child: Text(label)),
        AppStatusBadge(value, variant: variant),
      ],
    ),
  );

  String _membershipPeriodLabel(MembershipModel value) {
    final start = formatApiDate(value.startDate);
    final end = formatApiDate(value.endDate);
    if (start == '—' || end == '—') return '—';
    return '$start – $end';
  }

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

class _MembershipReceiptDialog extends StatelessWidget {
  const _MembershipReceiptDialog({
    required this.document,
    required this.receiptData,
    required this.code,
  });
  final TransactionReceiptDocument document;
  final ReceiptData receiptData;
  final String code;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Nota $code'),
    content: SizedBox(
      width: 219,
      height: 560,
      child: PdfViewer.data(document.pdfBytes, sourceName: code),
    ),
    actions: [
      FilledButton.icon(
        onPressed: () async {
          final result = await TransactionPrintService.printEscPosReceipt(
            ReceiptEscPosRenderer.render(receiptData),
          );
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(result.message ?? result.status.name)),
            );
          }
        },
        icon: const Icon(Icons.print_outlined),
        label: const Text('Cetak'),
      ),
      OutlinedButton.icon(
        onPressed: () async {
          try {
            final saved = await FilePicker.saveFile(
              fileName: 'Nota-Membership-${receiptData.transactionCode}.pdf',
              bytes: document.pdfBytes,
              mimeType: 'application/pdf',
              dialogTitle: 'Simpan nota Membership sebagai PDF',
            );
            if (!context.mounted || saved == null) return;
            await AppFeedback.showSuccess(
              context,
              title: 'Nota Tersimpan',
              message: 'Nota Membership berhasil disimpan sebagai PDF.',
            );
          } catch (error) {
            if (context.mounted) {
              await AppFeedback.showException(
                context,
                title: 'Unduh Nota Gagal',
                error: error,
              );
            }
          }
        },
        icon: const Icon(Icons.download_outlined),
        label: const Text('Unduh PDF'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  );
}

class _MembershipBinaryDialog extends StatelessWidget {
  const _MembershipBinaryDialog({required this.document, required this.code});
  final BinaryResponse document;
  final String code;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Bukti pembayaran $code'),
    content: SizedBox(
      width: 520,
      height: 560,
      child: document.contentType?.startsWith('image/') == true
          ? InteractiveViewer(
              child: Image.memory(document.bytes, fit: BoxFit.contain),
            )
          : const Center(child: Text('Format bukti tidak dapat dipreview.')),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  );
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
