// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/exceptions/app_exception.dart';
import '../../../core/formatters/date_time_formatter.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/models/pagination.dart';
import '../../../shared/widgets/app_data_table.dart';
import '../data/member_checkin_models.dart';
import 'member_checkin_providers.dart';

class MemberCheckinHistoryPage extends ConsumerStatefulWidget {
  const MemberCheckinHistoryPage({super.key, this.memberId});
  final int? memberId;
  @override
  ConsumerState<MemberCheckinHistoryPage> createState() =>
      _MemberCheckinHistoryPageState();
}

class _MemberCheckinHistoryPageState
    extends ConsumerState<MemberCheckinHistoryPage> {
  final uidController = TextEditingController();
  int page = 1;
  @override
  void dispose() {
    uidController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = MemberCheckinHistoryQuery(
      page: page,
      memberId: widget.memberId,
      uid: uidController.text,
    );
    final request = ref.watch(memberCheckinHistoryProvider(query));
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.memberId != null)
            Text(
              'Member #${widget.memberId}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          if (widget.memberId != null) const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: uidController,
                  onSubmitted: (_) => setState(() => page = 1),
                  decoration: const InputDecoration(
                    labelText: 'Filter UID kartu',
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              OutlinedButton(
                onPressed: () => setState(() {
                  uidController.clear();
                  page = 1;
                }),
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: request.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(describeException(error)),
                    FilledButton(
                      onPressed: () =>
                          ref.invalidate(memberCheckinHistoryProvider(query)),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
              data: (result) => _HistoryTable(
                result: result,
                page: page,
                hasFilter: uidController.text.trim().isNotEmpty,
                onPage: (value) => setState(() => page = value),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTable extends StatelessWidget {
  const _HistoryTable({
    required this.result,
    required this.page,
    required this.hasFilter,
    required this.onPage,
  });
  final PageResult<MemberCheckinHistoryModel> result;
  final int page;
  final bool hasFilter;
  final ValueChanged<int> onPage;
  @override
  Widget build(BuildContext context) {
    if (result.items.isEmpty) {
      return Center(
        child: Text(
          hasFilter
              ? 'Riwayat check-in tidak ditemukan untuk UID kartu yang dicari.'
              : 'Belum ada riwayat check-in.',
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: AppDataTable<MemberCheckinHistoryModel>(
            items: result.items,
            columns: [
              AppTableColumn(
                label: 'Kode',
                width: 190,
                cell: (item, _) => Text(item.code),
              ),
              AppTableColumn(
                label: 'Member',
                width: 220,
                cell: (item, _) => Text(
                  (item.member?['nama_member'] ?? 'Member #${item.memberId}')
                      .toString(),
                ),
              ),
              AppTableColumn(
                label: 'UID Kartu',
                width: 220,
                cell: (item, _) =>
                    Text((item.card?['uuid_kartu'] ?? '—').toString()),
              ),
              AppTableColumn(
                label: 'Operator',
                width: 160,
                cell: (item, _) => Text(item.operatorName ?? '—'),
              ),
              AppTableColumn(
                label: 'Waktu',
                width: 210,
                cell: (item, _) => Text(formatApiDateTime(item.checkedInAt)),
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
              onPressed: page > 1 ? () => onPage(page - 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              onPressed: page < result.meta.lastPage
                  ? () => onPage(page + 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }
}
