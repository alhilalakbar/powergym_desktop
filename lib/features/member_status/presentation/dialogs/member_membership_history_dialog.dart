import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';
import 'package:powergym_desktop/features/membership_transactions/data/models/membership_transaction_models.dart';
import 'package:powergym_desktop/features/membership_transactions/presentation/providers/membership_transaction_providers.dart';

class MemberMembershipHistoryDialog extends ConsumerStatefulWidget {
  const MemberMembershipHistoryDialog({
    required this.memberId,
    required this.memberName,
    required this.memberCode,
    super.key,
  });

  final int memberId;
  final String memberName;
  final String memberCode;

  @override
  ConsumerState<MemberMembershipHistoryDialog> createState() =>
      _MemberMembershipHistoryDialogState();
}

class _MemberMembershipHistoryDialogState
    extends ConsumerState<MemberMembershipHistoryDialog> {
  int page = 1;

  ({int memberId, int page}) get query =>
      (memberId: widget.memberId, page: page);

  @override
  Widget build(BuildContext context) {
    final request = ref.watch(memberMembershipHistoryProvider(query));
    return AlertDialog(
      title: const Text('Riwayat Membership'),
      content: SizedBox(
        width: 900,
        height: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${widget.memberName} (${widget.memberCode})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: request.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _ErrorState(
                  error: error,
                  onRetry: () =>
                      ref.invalidate(memberMembershipHistoryProvider(query)),
                ),
                data: (result) => result.items.isEmpty
                    ? const Center(child: Text('Belum ada riwayat membership.'))
                    : _HistoryTable(
                        result: result,
                        onPrevious: page > 1
                            ? () => setState(() => page--)
                            : null,
                        onNext: page < result.meta.lastPage
                            ? () => setState(() => page++)
                            : null,
                      ),
              ),
            ),
          ],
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
}

class _HistoryTable extends StatelessWidget {
  const _HistoryTable({
    required this.result,
    required this.onPrevious,
    required this.onNext,
  });

  final PageResult<MembershipModel> result;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: AppDataTable<MembershipModel>(
            items: result.items,
            columns: [
              AppTableColumn(
                label: 'ID Membership',
                width: 110,
                numeric: true,
                cell: (item, _) => Text('${item.id}'),
              ),
              AppTableColumn(
                label: 'Paket',
                width: 190,
                cell: (item, _) => Text(item.package?.name ?? 'Tidak tersedia'),
              ),
              AppTableColumn(
                label: 'Tanggal Mulai',
                width: 130,
                cell: (item, _) => Text(formatApiDate(item.startDate)),
              ),
              AppTableColumn(
                label: 'Tanggal Berakhir',
                width: 140,
                cell: (item, _) => Text(formatApiDate(item.endDate)),
              ),
              AppTableColumn(
                label: 'Status Membership',
                width: 150,
                cell: (item, _) => AppStatusBadge(item.status ?? '—'),
              ),
              AppTableColumn(
                label: 'Status Pembayaran',
                width: 150,
                cell: (item, _) => AppStatusBadge(
                  item.payment?.status ?? 'Tidak tersedia',
                  variant: AppStatusBadgeVariant.payment,
                ),
              ),
            ],
          ),
        ),
        AppTablePagination(
          meta: result.meta,
          onPrevious: onPrevious,
          onNext: onNext,
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(describeException(error), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}
