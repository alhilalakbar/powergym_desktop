// ignore_for_file: curly_braces_in_flow_control_structures, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/core/theme/app_spacing.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/master_data/presentation/providers/master_data_providers.dart';
import 'package:powergym_desktop/features/master_data/presentation/selection/member_selection.dart';
import 'package:powergym_desktop/shared/selection/selection_field.dart';
import 'package:powergym_desktop/features/rfid_management/data/models/rfid_management_models.dart';
import 'package:powergym_desktop/features/rfid_management/presentation/providers/rfid_management_providers.dart';

class RfidManagementPage extends ConsumerStatefulWidget {
  const RfidManagementPage({super.key});
  @override
  ConsumerState<RfidManagementPage> createState() => _RfidManagementPageState();
}

class _RfidManagementPageState extends ConsumerState<RfidManagementPage> {
  MemberModel? member;
  int page = 1;
  final uidController = TextEditingController();
  final uidFocusNode = FocusNode();

  @override
  void dispose() {
    uidController.dispose();
    uidFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cards = member == null
        ? null
        : ref.watch(rfidCardsProvider((memberId: member!.id, page: page)));
    final mutation = ref.watch(rfidMutationProvider);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Daftarkan kartu baru atau ganti kartu aktif member. Kartu lama tetap tersimpan sebagai riwayat kartu.',
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: SelectionField<MemberModel>(
                  label: 'Member',
                  source: MemberSelectionDataSource(
                    ref.read(masterDataRepositoryProvider),
                  ),
                  value: member,
                  onChanged: (value) => setState(() {
                    member = value;
                    page = 1;
                    uidController.clear();
                    uidFocusNode.requestFocus();
                  }),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _RfidCapturePanel(
                  controller: uidController,
                  focusNode: uidFocusNode,
                  busy: mutation.busy,
                  onChanged: () => setState(() {}),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              FilledButton.icon(
                onPressed:
                    member == null ||
                        mutation.busy ||
                        uidController.text.trim().isEmpty
                    ? null
                    : () => _save(context),
                icon: mutation.busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Simpan / Ganti'),
              ),
            ],
          ),
          if (mutation.error != null) ...[
            const SizedBox(height: AppSpacing.md),
            _Message(error: mutation.error!),
          ],
          if (mutation.success != null) ...[
            const SizedBox(height: AppSpacing.md),
            _Success(message: mutation.success!),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (member != null)
            TransactionToolbar(
              leading: IconButton(
                tooltip: 'Refresh',
                onPressed: cards!.isLoading
                    ? null
                    : () => ref.invalidate(
                        rfidCardsProvider((memberId: member!.id, page: page)),
                      ),
                icon: const Icon(Icons.refresh),
              ),
            ),
          if (member != null) const SizedBox(height: AppSpacing.md),
          Expanded(
            child: member == null
                ? const Center(
                    child: Text('Pilih member untuk melihat kartu RFID.'),
                  )
                : cards!.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, _) => _ErrorState(
                      error: error,
                      retry: () => ref.invalidate(
                        rfidCardsProvider((memberId: member!.id, page: page)),
                      ),
                    ),
                    data: (result) => _CardsTable(
                      result: result,
                      page: page,
                      onPage: (value) => setState(() => page = value),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    final result = await ref
        .read(rfidMutationProvider.notifier)
        .save(memberId: member!.id, uid: uidController.text);
    if (result != null && mounted) {
      uidController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kartu RFID berhasil disimpan.')),
      );
    }
  }
}

class _RfidCapturePanel extends StatelessWidget {
  const _RfidCapturePanel({
    required this.controller,
    required this.focusNode,
    required this.busy,
    required this.onChanged,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool busy;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SizedBox(
        width: double.infinity,
        height: 100,
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.nfc_outlined,
                    size: 42,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tempelkan Kartu RFID',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    controller.text.isEmpty
                        ? 'Menunggu kartu...'
                        : 'UID terbaca: ${controller.text}',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              child: SizedBox(
                width: 1,
                height: 1,
                child: Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    enabled: !busy,
                    autofocus: true,
                    onChanged: (_) => onChanged(),
                    onSubmitted: (_) => onChanged(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CardsTable extends StatelessWidget {
  const _CardsTable({
    required this.result,
    required this.page,
    required this.onPage,
  });
  final RfidCardListResult result;
  final int page;
  final ValueChanged<int> onPage;
  @override
  Widget build(BuildContext context) {
    if (result.items.isEmpty)
      return const Center(child: Text('Member belum memiliki kartu RFID.'));
    return Column(
      children: [
        Expanded(
          child: AppDataTable<RfidCardModel>(
            items: result.items,
            columns: [
              AppTableColumn(
                label: 'UID Kartu',
                width: 220,
                cell: (item, _) => Text(item.uid),
              ),
              AppTableColumn(
                label: 'Status',
                width: 120,
                cell: (item, _) => AppStatusBadge(item.status),
              ),
              AppTableColumn(
                label: 'Diterbitkan',
                width: 190,
                cell: (item, _) => Text(formatApiDateTime(item.issuedAt)),
              ),
              AppTableColumn(
                label: 'Dinonaktifkan',
                width: 190,
                cell: (item, _) => Text(formatApiDateTime(item.deactivatedAt)),
              ),
              AppTableColumn(
                label: 'Alasan',
                width: 180,
                cell: (item, _) => Text(item.inactiveReason ?? '—'),
              ),
            ],
          ),
        ),
        _Pager(meta: result.meta, page: page, onPage: onPage),
      ],
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({required this.meta, required this.page, required this.onPage});
  final dynamic meta;
  final int page;
  final ValueChanged<int> onPage;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      Text('Halaman ${meta.currentPage} dari ${meta.lastPage}'),
      IconButton(
        onPressed: page > 1 ? () => onPage(page - 1) : null,
        icon: const Icon(Icons.chevron_left),
      ),
      IconButton(
        onPressed: page < meta.lastPage ? () => onPage(page + 1) : null,
        icon: const Icon(Icons.chevron_right),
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
        Text(describeException(error)),
        FilledButton(onPressed: retry, child: const Text('Coba Lagi')),
      ],
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message({required this.error});
  final Object error;
  @override
  Widget build(BuildContext context) => Text(
    describeException(error),
    style: const TextStyle(color: AppColors.error),
  );
}

class _Success extends StatelessWidget {
  const _Success({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) =>
      Text(message, style: const TextStyle(color: AppColors.success));
}
