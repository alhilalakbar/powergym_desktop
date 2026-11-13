import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/exceptions/app_exception.dart';
import '../../../core/formatters/date_time_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/member_checkin_models.dart';
import 'member_checkin_providers.dart';

class MemberCheckinPage extends ConsumerStatefulWidget {
  const MemberCheckinPage({super.key});

  @override
  ConsumerState<MemberCheckinPage> createState() => _MemberCheckinPageState();
}

class _MemberCheckinPageState extends ConsumerState<MemberCheckinPage> {
  final controller = TextEditingController();
  final focusNode = FocusNode();

  @override
  void dispose() {
    controller.dispose();
    focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(memberCheckinProvider);
    final notifier = ref.read(memberCheckinProvider.notifier);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Masukkan UID kartu atau gunakan scanner RFID USB HID pada field yang sama.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          focusNode: focusNode,
                          autofocus: true,
                          enabled: !state.previewBusy && !state.checkinBusy,
                          textInputAction: TextInputAction.search,
                          decoration: const InputDecoration(
                            labelText: 'UID Kartu RFID',
                            hintText: 'Ketik UID atau scan kartu RFID',
                            prefixIcon: Icon(Icons.nfc_outlined),
                          ),
                          onChanged: notifier.setUid,
                          onSubmitted: (_) => notifier.preview(),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      FilledButton.icon(
                        onPressed: state.previewBusy || state.checkinBusy
                            ? null
                            : notifier.preview,
                        icon: state.previewBusy
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.search),
                        label: const Text('Cari Member'),
                      ),
                    ],
                  ),
                ),
              ),
              if (state.error != null) ...[
                const SizedBox(height: AppSpacing.md),
                _ErrorBanner(error: state.error!),
              ],
              if (state.result != null) ...[
                const SizedBox(height: AppSpacing.md),
                _SuccessBanner(result: state.result!),
              ],
              const SizedBox(height: AppSpacing.md),
              if (state.preview != null)
                _PreviewCard(state: state, onCheckin: notifier.checkin),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.state, required this.onCheckin});
  final MemberCheckinState state;
  final VoidCallback onCheckin;

  @override
  Widget build(BuildContext context) {
    final preview = state.preview!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Preview Member',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                _StatusChip(
                  label: preview.eligible
                      ? 'Siap Check In'
                      : 'Tidak Memenuhi Syarat',
                  positive: preview.eligible,
                ),
              ],
            ),
            const Divider(height: AppSpacing.xl),
            Wrap(
              spacing: 48,
              runSpacing: AppSpacing.lg,
              children: [
                _Info(label: 'Nama member', value: preview.member.name),
                _Info(label: 'Kode member', value: preview.member.code),
                _Info(label: 'UID kartu', value: preview.card.uid),
                _Info(label: 'Status kartu', value: preview.card.status),
                _Info(
                  label: 'Status membership',
                  value: preview.membership.status,
                ),
                _Info(
                  label: 'Masa aktif',
                  value:
                      '${formatApiDate(preview.membership.startDate)} — ${formatApiDate(preview.membership.endDate)}',
                ),
              ],
            ),
            if (preview.lastCheckin != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Check-in terakhir: ${formatApiDateTime(preview.lastCheckin)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: state.canCheckin ? onCheckin : null,
                icon: state.checkinBusy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login_rounded),
                label: const Text('Check In Member'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 240,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleMedium),
      ],
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.positive});
  final String label;
  final bool positive;
  @override
  Widget build(BuildContext context) => Chip(
    label: Text(label),
    avatar: Icon(
      positive ? Icons.check_circle_outline : Icons.warning_amber_rounded,
      size: 18,
      color: positive ? AppColors.success : AppColors.warning,
    ),
  );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.error});
  final Object error;
  @override
  Widget build(BuildContext context) {
    final reason = checkinReason(error);
    final message = switch (reason) {
      'uid_not_found' => 'Kartu RFID tidak dikenal.',
      'card_inactive' => 'Kartu RFID tidak aktif.',
      'member_inactive' => 'Member tidak aktif.',
      'membership_ineligible' =>
        'Membership member tidak valid atau belum dibayar.',
      'checkin_cooldown' => 'Member baru saja melakukan check-in. Silakan tunggu sampai interval selesai.',
      _ => describeException(error),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      color: AppColors.error.withValues(alpha: .14),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}

class _SuccessBanner extends StatelessWidget {
  const _SuccessBanner({required this.result});
  final MemberCheckinModel result;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    color: AppColors.success.withValues(alpha: .14),
    child: Row(
      children: [
        const Icon(Icons.check_circle_outline, color: AppColors.success),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Check-in berhasil dicatat dengan kode ${result.code} pada ${formatApiDateTime(result.checkedInAt)}.',
          ),
        ),
      ],
    ),
  );
}
