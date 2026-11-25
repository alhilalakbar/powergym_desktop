import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/currency_formatter.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/features/purchasing/shared/presentation/widgets/purchase_status_badge.dart';
import 'package:powergym_desktop/features/purchasing/requests/presentation/dialogs/purchase_document_preview_dialog.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';
import 'package:powergym_desktop/features/purchasing_reports/data/models/purchasing_report_models.dart';
import 'package:powergym_desktop/features/purchasing_reports/presentation/providers/purchasing_report_providers.dart';

class PurchasingReportDetailPage extends ConsumerWidget {
  const PurchasingReportDetailPage({required this.purchaseId, super.key});
  final int purchaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(purchasingReportDetailProvider(purchaseId));
    return Padding(
      padding: const EdgeInsets.all(24),
      child: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorState(
          error: error,
          retry: () =>
              ref.invalidate(purchasingReportDetailProvider(purchaseId)),
        ),
        data: (report) => ListView(
          children: [
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/reports/purchases');
                    }
                  },
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Kembali'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _ReportSummary(report: report, ref: ref),
            _History(
              title: 'Riwayat Penerimaan',
              rows: report.receipts
                  .map(
                    (row) =>
                        '${row.code} • ${formatApiDateTime(row.date)} • ${row.note ?? '—'}',
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportSummary extends StatelessWidget {
  const _ReportSummary({required this.report, required this.ref});
  final PurchasingReportModel report;
  final WidgetRef ref;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tanggal: ${formatApiDateTime(report.purchaseDate)}'),
          Text('Supplier: ${report.supplier?.name ?? '—'}'),
          Text('Permintaan: ${report.request?.code ?? '—'}'),
          Text('Metode pembayaran: ${report.paymentMethod}'),
          Text('Total: ${formatRupiahValue(report.total)}'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (report.supplierNoteAvailable)
                _DocumentButton(
                  report: report,
                  ref: ref,
                  type: 'bukti_nota',
                  label: 'Lihat Nota',
                ),
              if (report.paymentProofAvailable)
                _DocumentButton(
                  report: report,
                  ref: ref,
                  type: 'bukti_pembayaran',
                  label: 'Lihat Bukti Pembayaran',
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              PurchaseStatusBadge(report.paymentStatus),
              PurchaseStatusBadge(report.receiptStatus),
              PurchaseStatusBadge(report.purchaseStatus),
            ],
          ),
          const Divider(height: 28),
          Text('Produk', style: Theme.of(context).textTheme.titleMedium),
          ...report.details.map(
            (detail) => ListTile(
              title: Text(
                detail.product?.name ?? 'Produk #${detail.productId}',
              ),
              subtitle: Text(
                '${detail.quantity} unit • ${formatRupiahValue(detail.unitPrice)}',
              ),
              trailing: Text(formatRupiahValue(detail.subtotal)),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DocumentButton extends StatelessWidget {
  const _DocumentButton({
    required this.report,
    required this.ref,
    required this.type,
    required this.label,
  });
  final PurchasingReportModel report;
  final WidgetRef ref;
  final String type, label;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () => _open(context),
    icon: const Icon(Icons.visibility_outlined),
    label: Text(label),
  );

  Future<void> _open(BuildContext context) async {
    try {
      final document = await ref
          .read(purchasingReportRepositoryProvider)
          .document(report.id, type);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => PurchaseDocumentPreviewDialog(
          document: document,
          title: label,
          sourceName: 'purchase-report/${report.id}/$type',
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      await AppFeedback.showException(
        context,
        title: '$label Tidak Tersedia',
        error: error,
      );
    }
  }
}

class _History extends StatelessWidget {
  const _History({required this.title, required this.rows});
  final String title;
  final List<String> rows;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          ...rows.map((row) => ListTile(title: Text(row))),
        ],
      ),
    ),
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
              ? (error as AppException).message
              : 'Gagal memuat detail laporan.',
        ),
        FilledButton(onPressed: retry, child: const Text('Coba lagi')),
      ],
    ),
  );
}
