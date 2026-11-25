import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/formatters/date_time_formatter.dart';
import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/core/theme/app_spacing.dart';
import 'package:powergym_desktop/features/member_status/data/models/member_status_models.dart';
import 'package:powergym_desktop/features/member_status/data/repositories/member_status_repository.dart';
import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/features/member_status/presentation/dialogs/member_membership_history_dialog.dart';

final memberStatusRepositoryProvider = Provider<MemberStatusRepository>(
  (ref) => MemberStatusRepository(ref.watch(apiClientProvider)),
);

class MemberStatusPage extends ConsumerStatefulWidget {
  const MemberStatusPage({super.key});

  @override
  ConsumerState<MemberStatusPage> createState() => _MemberStatusPageState();
}

class _MemberStatusPageState extends ConsumerState<MemberStatusPage> {
  final controller = TextEditingController();
  final focusNode = FocusNode();

  MemberStatusModel? result;
  Object? error;

  bool busy = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    focusNode.dispose();
    super.dispose();
  }

  Future<void> _find({String? uid, String? code, int? id}) async {
    final normalizedUid = uid?.trim();

    if (busy ||
        (normalizedUid?.isEmpty ?? true) && code == null && id == null) {
      return;
    }

    setState(() {
      busy = true;
      error = null;
    });

    try {
      final value = await ref
          .read(memberStatusRepositoryProvider)
          .find(uid: normalizedUid, code: code, id: id);

      if (mounted) {
        setState(() {
          result = value;
          busy = false;
        });
      }
    } catch (exception) {
      if (mounted) {
        setState(() {
          error = exception;
          busy = false;
        });
      }
    } finally {
      if (mounted) {
        controller.clear();

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && focusNode.canRequestFocus) {
            focusNode.requestFocus();
          }
        });
      }
    }
  }

  void _prepareNextScan() {
    setState(() {
      error = null;
      result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RfidWaitingPanel(
            busy: busy,
            controller: controller,
            focusNode: focusNode,
            enabled: !busy,
            message: error != null
                ? 'Gagal memeriksa status. Silakan tempelkan kartu kembali.'
                : result != null
                ? 'Kartu berhasil dibaca'
                : 'Menunggu kartu...',
            onChanged: (value) {
              if (value.isNotEmpty && (result != null || error != null)) {
                _prepareNextScan();
              }
            },
            onSubmitted: (uid) {
              _find(uid: uid);
            },
          ),

          if (error != null) ...[
            const SizedBox(height: AppSpacing.md),
            _ErrorBanner(error: error!),
          ],

          const SizedBox(height: AppSpacing.lg),

          if (result != null)
            Expanded(
              child: SingleChildScrollView(child: _ResultCard(result: result!)),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// RFID PANEL
// ============================================================

class _RfidWaitingPanel extends StatelessWidget {
  const _RfidWaitingPanel({
    required this.busy,
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.message,
    required this.onChanged,
    required this.onSubmitted,
  });

  final bool busy;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final String message;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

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
                    'Tempelkan kartu RFID pada reader untuk memeriksa status membership.',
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

            // Hidden input untuk USB HID RFID reader.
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
                    onSubmitted: (_) {
                      onSubmitted(controller.text);
                    },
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
// ERROR BANNER
// ============================================================

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      color: AppColors.error.withValues(alpha: .14),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Member tidak dapat ditemukan atau status tidak dapat diperiksa.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MEMBER STATUS RESULT
// ============================================================

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final MemberStatusModel result;

  @override
  Widget build(BuildContext context) {
    final membership = result.membership;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(result.name, style: Theme.of(context).textTheme.headlineSmall),

            Text(result.code, style: Theme.of(context).textTheme.bodyMedium),

            const Divider(height: AppSpacing.xl),

            if (membership == null)
              const Text('Member belum memiliki membership yang berlaku.')
            else
              Wrap(
                spacing: AppSpacing.xl,
                runSpacing: AppSpacing.md,
                children: [
                  _Info('Paket', membership.packageName ?? '—'),
                  _Info('Mulai', formatApiDate(membership.startDate)),
                  _Info('Berakhir', formatApiDate(membership.endDate)),
                  _Info('Status', membership.status),
                  _Info(
                    'Sisa masa berlaku',
                    '${membership.remainingDays ?? 0} hari',
                  ),
                ],
              ),

            const SizedBox(height: AppSpacing.md),

            Text(
              'Kartu RFID: ${result.rfid.registered ? (result.rfid.status ?? 'Terdaftar') : 'Belum terdaftar'}',
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => MemberMembershipHistoryDialog(
                  memberId: result.memberId,
                  memberName: result.name,
                  memberCode: result.code,
                ),
              ),
              icon: const Icon(Icons.history),
              label: const Text('Riwayat Membership'),
            ),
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
  const _Info(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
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
