import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/core/theme/app_spacing.dart';
import 'package:powergym_desktop/features/member_checkin/data/models/member_checkin_models.dart';
import 'package:powergym_desktop/features/member_checkin/presentation/providers/member_checkin_providers.dart';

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
    ref.listen<MemberCheckinState>(memberCheckinProvider, (previous, next) {
      final checkinSucceeded = previous?.result == null && next.result != null;

      final operationFailed =
          previous != null &&
          (previous.previewBusy || previous.checkinBusy) &&
          !next.previewBusy &&
          !next.checkinBusy &&
          next.error != null;

      if (checkinSucceeded || operationFailed) {
        controller.clear();

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            focusNode.requestFocus();
          }
        });
      }
    });

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _RfidWaitingPanel(
                busy: state.previewBusy || state.checkinBusy,
                message: state.error == null
                    ? ''
                    : 'Pembacaan gagal. Silakan tempelkan kartu kembali.',
                controller: controller,
                focusNode: focusNode,
                enabled: !state.previewBusy && !state.checkinBusy,
                onChanged: notifier.setUid,
                onSubmitted: notifier.preview,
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

              if (state.preview != null) _PreviewCard(state: state),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// RFID WAITING PANEL
// ============================================================

class _RfidWaitingPanel extends StatelessWidget {
  const _RfidWaitingPanel({
    required this.busy,
    required this.message,
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.onChanged,
    required this.onSubmitted,
  });

  final bool busy;
  final String message;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SizedBox(
        width: double.infinity,
        height: 220,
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
                    size: 72,
                    color: Theme.of(context).colorScheme.primary,
                  ),

                  const SizedBox(height: AppSpacing.md),

                  Text(
                    'Silakan Tempelkan Kartu Member',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),

                  const SizedBox(height: AppSpacing.xs),

                  const Text(
                    'Tempelkan kartu RFID pada reader untuk melakukan check-in.',
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: AppSpacing.md),

                  if (busy)
                    const CircularProgressIndicator()
                  else
                    Text(message, textAlign: TextAlign.center),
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
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: true,
                    enabled: enabled,
                    onChanged: onChanged,
                    onSubmitted: (_) => onSubmitted(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// MEMBER PREVIEW
// ============================================================

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.state});

  final MemberCheckinState state;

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

            if (state.checkinBusy)
              const Center(child: LinearProgressIndicator()),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// MEMBER INFORMATION
// ============================================================

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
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
}

// ============================================================
// MEMBERSHIP STATUS CHIP
// ============================================================

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.positive});

  final String label;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      avatar: Icon(
        positive ? Icons.check_circle_outline : Icons.warning_amber_rounded,
        size: 18,
        color: positive ? AppColors.success : AppColors.warning,
      ),
    );
  }
}

// ============================================================
// ERROR BANNER
// ============================================================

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

// ============================================================
// SUCCESS BANNER
// ============================================================

class _SuccessBanner extends StatelessWidget {
  const _SuccessBanner({required this.result});

  final MemberCheckinModel result;

  @override
  Widget build(BuildContext context) {
    return Container(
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
}
