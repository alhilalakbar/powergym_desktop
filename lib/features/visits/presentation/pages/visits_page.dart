// ignore_for_file: curly_braces_in_flow_control_structures, use_build_context_synchronously

import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/core/network/api_client.dart';
import 'package:powergym_desktop/core/theme/app_spacing.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/shared/utils/ui_copy.dart';
import 'package:powergym_desktop/features/visits/data/models/visit_models.dart';
import 'package:powergym_desktop/features/visits/presentation/providers/visit_providers.dart';
import 'package:powergym_desktop/features/visits/presentation/receipts/visit_print_service.dart';
import 'package:powergym_desktop/features/visits/presentation/widgets/visit_receipt.dart';
import 'package:powergym_desktop/shared/receipts/models/receipt_data.dart';

class VisitsPage extends ConsumerStatefulWidget {
  const VisitsPage({super.key});
  @override
  ConsumerState<VisitsPage> createState() => _VisitsPageState();
}

class _VisitsPageState extends ConsumerState<VisitsPage> {
  int page = 1;
  String? status, method;
  String search = '';
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = VisitQuery(
      page: page,
      status: status,
      method: method,
      search: search.isEmpty ? null : search,
    );
    final state = ref.watch(visitsProvider(query));
    final mutation = ref.watch(visitMutationProvider);
    final isKasir = ref.watch(authControllerProvider).user?.roleName == 'Kasir';
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TransactionToolbar(
            leading: IconButton(
              tooltip: 'Refresh',
              onPressed: state.isLoading
                  ? null
                  : () => ref.invalidate(visitsProvider(query)),
              icon: const Icon(Icons.refresh),
            ),
            filters: [
              _filter(
                'Status',
                status,
                const {
                  'pending': 'Pending',
                  'berhasil': 'Berhasil',
                  'dibatalkan': 'Dibatalkan',
                },
                (value) => setState(() {
                  status = value;
                  page = 1;
                }),
              ),
              _filter(
                'Metode',
                method,
                const {'qris': 'QRIS', 'tunai': 'Tunai'},
                (value) => setState(() {
                  method = value;
                  page = 1;
                }),
              ),
            ],
            center: isKasir
                ? FilledButton.icon(
                    onPressed: mutation.busy ? null : () => _create(context),
                    icon: mutation.busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add),
                    label: const Text('Catat Visit'),
                  )
                : null,
            search: TextField(
              decoration: const InputDecoration(
                labelText: 'Cari kunjungan',
                hintText: 'Kode visit',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          if (mutation.status == VisitMutationStatus.error &&
              mutation.error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              describeException(mutation.error!),
              style: const TextStyle(color: Colors.red),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(describeException(error)),
                    FilledButton(
                      onPressed: () => ref.invalidate(visitsProvider(query)),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
              data: (result) => _table(result, mutation, isKasir),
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
      setState(() {
        search = value.trim();
        page = 1;
      });
    });
  }

  Widget _filter(
    String label,
    String? value,
    Map<String, String> items,
    ValueChanged<String?> changed,
  ) => SizedBox(
    width: 120,
    child: DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem(value: null, child: Text('Semua')),
        ...items.entries.map(
          (entry) =>
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        ),
      ],
      onChanged: changed,
    ),
  );
  Widget _table(
    VisitListResult result,
    VisitMutationState mutation,
    bool isKasir,
  ) {
    if (result.items.isEmpty) {
      final hasCriteria = search.isNotEmpty || status != null || method != null;
      return Center(
        child: Text(
          UiCopy.emptyList(
            entity: 'Kunjungan non-member',
            hasCriteria: hasCriteria,
            initialMessage: 'Belum ada kunjungan non-member.',
          ),
          textAlign: TextAlign.center,
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: AppDataTable<VisitModel>(
            items: result.items,
            columns: [
              AppTableColumn(
                label: 'Kode',
                width: 190,
                cell: (item, _) => Text(item.code),
              ),
              AppTableColumn(
                label: 'Tanggal',
                width: 210,
                cell: (item, _) => Text(formatApiDateTime(item.visitedAt)),
              ),
              AppTableColumn(
                label: 'Biaya',
                width: 130,
                numeric: true,
                cell: (item, _) => Text(formatRupiahValue(item.fee)),
              ),
              AppTableColumn(
                label: 'Metode',
                width: 100,
                cell: (item, _) =>
                    Text(item.method == 'qris' ? 'QRIS' : 'Tunai'),
              ),
              AppTableColumn(
                label: 'Status',
                width: 130,
                cell: (item, _) => AppStatusBadge(
                  item.status,
                  variant: AppStatusBadgeVariant.payment,
                ),
              ),
              AppTableColumn(
                label: 'Aksi',
                width: 190,
                cell: (item, _) => Wrap(
                  children: [
                    IconButton(
                      tooltip: 'Detail',
                      onPressed: () => _showDetail(context, item),
                      icon: const Icon(Icons.visibility_outlined),
                    ),
                    if (item.proofAvailable)
                      IconButton(
                        tooltip: 'Lihat bukti pembayaran',
                        onPressed: () => _showProof(context, item),
                        icon: const Icon(Icons.image_outlined),
                      ),
                    if (item.status == 'berhasil')
                      IconButton(
                        tooltip: 'Cetak bukti pembayaran',
                        onPressed: () => _showReceipt(context, item),
                        icon: const Icon(Icons.print_outlined),
                      ),
                    if (isKasir && item.status == 'pending') ...[
                      if (item.method == 'qris')
                        IconButton(
                          tooltip: item.proofAvailable
                              ? 'Ganti bukti pembayaran'
                              : 'Upload bukti pembayaran',
                          onPressed: mutation.busy
                              ? null
                              : () => _uploadProof(item),
                          icon: const Icon(Icons.upload_file_outlined),
                        ),
                      IconButton(
                        tooltip: 'Konfirmasi pembayaran',
                        onPressed: mutation.busy ? null : () => _confirm(item),
                        icon: const Icon(Icons.check),
                      ),
                      IconButton(
                        tooltip: 'Batalkan kunjungan',
                        onPressed: mutation.busy ? null : () => _cancel(item),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'Halaman ${result.meta.currentPage} dari ${result.meta.lastPage}',
            ),
            IconButton(
              onPressed: page > 1 ? () => setState(() => page--) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              onPressed: page < result.meta.lastPage
                  ? () => setState(() => page++)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _create(BuildContext context) async {
    final method = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Metode pembayaran'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'tunai'),
            child: const Text('Tunai'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'qris'),
            child: const Text('QRIS'),
          ),
        ],
      ),
    );
    if (method == null || !mounted) return;
    final result = await ref
        .read(visitMutationProvider.notifier)
        .run(() => ref.read(visitRepositoryProvider).create(method));
    if (result != null && mounted) {
      ref.invalidate(visitsProvider);
      await AppFeedback.showSuccess(
        context,
        title: 'Kunjungan Berhasil Dicatat',
        message: 'Kunjungan non-member berhasil dicatat.',
      );
    }
  }

  Future<void> _confirm(VisitModel visit) async {
    final result = await ref
        .read(visitMutationProvider.notifier)
        .run(() => ref.read(visitRepositoryProvider).confirm(visit.id));
    if (result != null && mounted) {
      ref.invalidate(visitsProvider);
      await AppFeedback.showSuccess(
        context,
        title: 'Pembayaran Berhasil Dikonfirmasi',
        message: 'Pembayaran visit berhasil dikonfirmasi.',
      );
      final printResult = await SystemVisitPrintService().print(result);
      if (mounted)
        _showMessage(printResult.message ?? _printStatus(printResult.status));
    }
  }

  Future<void> _cancel(VisitModel visit) async {
    final result = await ref
        .read(visitMutationProvider.notifier)
        .run(() => ref.read(visitRepositoryProvider).cancel(visit.id));
    if (result != null && mounted) {
      ref.invalidate(visitsProvider);
      await AppFeedback.showSuccess(
        context,
        title: 'Kunjungan Dibatalkan',
        message: 'Kunjungan berhasil dibatalkan.',
      );
    }
  }

  Future<void> _showProof(BuildContext context, VisitModel visit) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _VisitProofPreviewDialog(visit: visit),
    );
  }

  Future<void> _showDetail(BuildContext context, VisitModel visit) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _VisitDetailDialog(visitId: visit.id),
    );
  }

  Future<void> _uploadProof(VisitModel visit) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
    );
    final path = result.isEmpty ? null : result.first.path;
    if (path == null || !mounted) return;
    if (await File(path).length() > 5 * 1024 * 1024) {
      _showMessage('Ukuran bukti maksimal 5 MB.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _ProofUploadDialog(filePath: path),
    );
    if (confirmed != true || !mounted) return;
    final uploaded = await ref
        .read(visitMutationProvider.notifier)
        .uploadProof(visit.id, filePath: path);
    if (!mounted) return;
    if (uploaded != null) {
      ref.invalidate(visitsProvider);
      _showMessage('Bukti pembayaran berhasil diunggah.');
    } else {
      _showMessage(describeException(ref.read(visitMutationProvider).error!));
    }
  }

  Future<void> _showReceipt(BuildContext context, VisitModel visit) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _VisitReceiptDialog(visit: visit),
    );
  }

  String _printStatus(PrintJobStatus status) => switch (status) {
    PrintJobStatus.submitted => 'Print job diterima spooler.',
    PrintJobStatus.rejected => 'Print job ditolak.',
    PrintJobStatus.unavailable => 'Printer tidak tersedia.',
    PrintJobStatus.unknown => 'Status print job tidak diketahui.',
  };

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ProofUploadDialog extends StatelessWidget {
  const _ProofUploadDialog({required this.filePath});
  final String filePath;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Preview bukti pembayaran'),
    content: SizedBox(
      width: 520,
      height: 520,
      child: Image.file(
        File(filePath),
        fit: BoxFit.contain,
        errorBuilder: (_, error, stackTrace) =>
            const Center(child: Text('Gambar tidak dapat ditampilkan.')),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: const Text('Unggah'),
      ),
    ],
  );
}

class _VisitReceiptDialog extends StatelessWidget {
  const _VisitReceiptDialog({required this.visit});

  final VisitModel visit;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Bukti Pembayaran Visit'),
    content: SingleChildScrollView(
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
        child: VisitReceipt(data: receiptDataFromVisit(visit)),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
      FilledButton.icon(
        onPressed: () async {
          try {
            final result = await SystemVisitPrintService().print(
              visit,
              reprint: true,
            );
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(result.message ?? 'Print job diproses.'),
                ),
              );
            }
          } catch (error) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Print gagal: ${describeException(error)}'),
                ),
              );
            }
          }
        },
        icon: const Icon(Icons.print_outlined),
        label: const Text('Kirim ke printer'),
      ),
    ],
  );
}

class _VisitDetailDialog extends ConsumerStatefulWidget {
  const _VisitDetailDialog({required this.visitId});

  final int visitId;

  @override
  ConsumerState<_VisitDetailDialog> createState() => _VisitDetailDialogState();
}

class _VisitDetailDialogState extends ConsumerState<_VisitDetailDialog> {
  late final Future<VisitModel> _visit;

  @override
  void initState() {
    super.initState();
    _visit = ref.read(visitRepositoryProvider).visit(widget.visitId);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Detail Kunjungan Non-Member'),
    content: SizedBox(
      width: 560,
      child: FutureBuilder<VisitModel>(
        future: _visit,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return SizedBox(
              height: 180,
              child: Center(child: Text(describeException(snapshot.error!))),
            );
          }
          final visit = snapshot.data;
          if (visit == null) {
            return const SizedBox(
              height: 180,
              child: Center(child: Text('Detail visit tidak tersedia.')),
            );
          }
          return _detailContent(context, visit);
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  );

  Widget _detailContent(BuildContext context, VisitModel visit) => ListView(
    shrinkWrap: true,
    children: [
      _line('Kode Visit', visit.code),
      _line('Tanggal kunjungan', formatApiDateTime(visit.visitedAt)),
      _line('Biaya', formatRupiahValue(visit.fee)),
      _line('Metode pembayaran', visit.method == 'qris' ? 'QRIS' : 'Tunai'),
      _line('Status pembayaran', UiCopy.statusLabel(visit.status)),
      _line('Waktu pembayaran berhasil', formatApiDateTime(visit.paidAt)),
      _line('Operator pencatat', visit.operatorName ?? '—'),
      _line(
        'Bukti pembayaran',
        visit.proofAvailable ? 'Tersedia' : 'Belum tersedia',
      ),
      if (visit.proofAvailable)
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => _VisitProofPreviewDialog(visit: visit),
            ),
            icon: const Icon(Icons.image_outlined),
            label: const Text('Lihat bukti pembayaran'),
          ),
        ),
      if (visit.status == 'berhasil')
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => _VisitReceiptDialog(visit: visit),
            ),
            icon: const Icon(Icons.print_outlined),
            label: const Text('Cetak bukti pembayaran'),
          ),
        ),
    ],
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 190, child: Text(label)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _VisitProofPreviewDialog extends ConsumerStatefulWidget {
  const _VisitProofPreviewDialog({required this.visit});

  final VisitModel visit;

  @override
  ConsumerState<_VisitProofPreviewDialog> createState() =>
      _VisitProofPreviewDialogState();
}

class _VisitProofPreviewDialogState
    extends ConsumerState<_VisitProofPreviewDialog> {
  late final Future<BinaryResponse> _proof;

  @override
  void initState() {
    super.initState();
    _proof = ref.read(visitRepositoryProvider).paymentProof(widget.visit.id);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Bukti pembayaran ${widget.visit.code}'),
    content: SizedBox(
      width: 520,
      height: 560,
      child: FutureBuilder<BinaryResponse>(
        future: _proof,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                describeException(snapshot.error!),
                textAlign: TextAlign.center,
              ),
            );
          }
          final response = snapshot.data;
          if (response == null || response.bytes.isEmpty) {
            return const Center(
              child: Text('Bukti pembayaran tidak tersedia.'),
            );
          }
          if (response.contentType?.startsWith('image/') != true) {
            return const Center(
              child: Text('Format bukti pembayaran tidak dapat dipreview.'),
            );
          }
          return InteractiveViewer(
            child: Center(
              child: Image.memory(response.bytes, fit: BoxFit.contain),
            ),
          );
        },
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
