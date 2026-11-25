import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/core/theme/app_spacing.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/features/member_checkin/data/models/member_checkin_models.dart';
import 'package:powergym_desktop/features/member_checkin/presentation/providers/member_checkin_providers.dart';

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
  final uidFocusNode = FocusNode();

  int page = 1;

  String scannedUid = '';

  @override
  void dispose() {
    uidController.dispose();
    uidFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = MemberCheckinHistoryQuery(
      page: page,
      memberId: widget.memberId,
      uid: scannedUid,
    );

    final request = ref.watch(memberCheckinHistoryProvider(query));

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.memberId != null) ...[
            Text(
              'Member #${widget.memberId}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          _buildRfidPanel(),

          _buildClearFilterButton(),

          const SizedBox(height: AppSpacing.lg),
          TransactionToolbar(
            leading: IconButton(
              tooltip: 'Refresh',
              onPressed: request.isLoading
                  ? null
                  : () => ref.invalidate(memberCheckinHistoryProvider(query)),
              icon: const Icon(Icons.refresh),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          Expanded(
            child: request.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _buildErrorState(error, query),
              data: (result) => _HistoryTable(
                result: result,
                page: page,
                hasFilter: scannedUid.isNotEmpty,
                onPage: (value) => setState(() {
                  page = value;
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRfidPanel() {
    return Card(
      child: SizedBox(
        width: double.infinity,
        height: 190,
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(Icons.nfc_outlined, size: 42),
                  const SizedBox(height: 8),

                  const Text(
                    'Silakan Tempelkan Kartu RFID',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),

                  const SizedBox(height: 4),

                  const Text(
                    'Tempelkan kartu pada reader untuk memfilter riwayat check-in.',
                    textAlign: TextAlign.center,
                  ),

                  if (scannedUid.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Filter aktif: $scannedUid',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
            ),

            // Hidden input untuk menangkap UID dari USB HID RFID reader.
            Positioned(
              left: 0,
              top: 0,
              child: SizedBox(
                width: 1,
                height: 1,
                child: Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: uidController,
                    focusNode: uidFocusNode,
                    autofocus: true,
                    onSubmitted: _handleRfidScan,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleRfidScan(String value) {
    final uid = value.trim();

    if (uid.isEmpty) {
      uidController.clear();
      uidFocusNode.requestFocus();
      return;
    }

    setState(() {
      scannedUid = uid;
      page = 1;
      uidController.clear();
    });

    // Siapkan input untuk scan kartu berikutnya.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        uidFocusNode.requestFocus();
      }
    });
  }

  Widget _buildClearFilterButton() {
    return Align(
      alignment: Alignment.centerRight,
      child: OutlinedButton(
        onPressed: () {
          setState(() {
            scannedUid = '';
            uidController.clear();
            page = 1;
          });

          uidFocusNode.requestFocus();
        },
        child: const Text('Hapus Filter'),
      ),
    );
  }

  Widget _buildErrorState(Object error, MemberCheckinHistoryQuery query) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(describeException(error)),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: () {
              ref.invalidate(memberCheckinHistoryProvider(query));
            },
            child: const Text('Coba lagi'),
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
          textAlign: TextAlign.center,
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

        _buildPagination(),
      ],
    );
  }

  Widget _buildPagination() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text('Halaman ${result.meta.currentPage} dari ${result.meta.lastPage}'),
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
    );
  }
}
