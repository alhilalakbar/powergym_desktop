import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/core/theme/app_spacing.dart';
import 'package:powergym_desktop/features/notifications/data/models/active_notification_models.dart';
import 'package:powergym_desktop/features/notifications/presentation/providers/notification_controller.dart';

class NotificationCenter extends StatelessWidget {
  const NotificationCenter({
    required this.state,
    required this.onRefresh,
    required this.onNotificationTap,
    super.key,
  });

  final AsyncValue<ActiveNotificationState> state;
  final VoidCallback onRefresh;
  final ValueChanged<ActiveNotification> onNotificationTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 12,
      borderRadius: BorderRadius.circular(AppColors.radiusMedium),
      child: SizedBox(
        width: 380,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: state.when(
            loading: () => const SizedBox(
              height: 100,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => _ErrorState(
              message: 'Notifikasi tidak dapat dimuat.',
              onRefresh: onRefresh,
            ),
            data: (value) =>
                _DataState(state: value, onNotificationTap: onNotificationTap),
          ),
        ),
      ),
    );
  }
}

class _DataState extends StatelessWidget {
  const _DataState({required this.state, required this.onNotificationTap});

  final ActiveNotificationState state;
  final ValueChanged<ActiveNotification> onNotificationTap;

  @override
  Widget build(BuildContext context) {
    if (state.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Center(child: Text('Tidak ada notifikasi aktif.')),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 460),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: state.items.length,
        separatorBuilder: (_, _) => const Divider(color: AppColors.border),
        itemBuilder: (context, index) {
          final item = state.items[index];
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(item.title),
            subtitle: Text(
              item.type == 'stock_minimum'
                  ? '${item.message}\n${item.productName} · Stok ${item.stockActual} / Min ${item.stockMinimum} · Kurang ${item.stockShortage} unit'
                  : '${item.message}\n${item.entityCode}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: item.type == 'stock_minimum'
                ? Text(item.status)
                : Text(item.status),
            onTap: () => onNotificationTap(item),
          );
        },
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRefresh});

  final String message;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(message, textAlign: TextAlign.center),
      const SizedBox(height: AppSpacing.sm),
      OutlinedButton.icon(
        onPressed: onRefresh,
        icon: const Icon(Icons.refresh),
        label: const Text('Coba lagi'),
      ),
    ],
  );
}
