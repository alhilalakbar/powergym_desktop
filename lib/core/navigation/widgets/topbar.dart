import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/core/theme/app_spacing.dart';
import 'package:powergym_desktop/features/authentication/domain/auth_user.dart';
import 'package:powergym_desktop/features/notifications/data/models/active_notification_models.dart';
import 'package:powergym_desktop/features/notifications/presentation/widgets/notification_center.dart';
import 'package:powergym_desktop/features/notifications/presentation/providers/notification_controller.dart';
import 'package:powergym_desktop/shared/widgets/auto_sizing_title.dart';

class Topbar extends StatelessWidget {
  const Topbar({
    required this.title,
    required this.onMenuPressed,
    this.user,
    this.onLogout,
    this.notificationState,
    this.onNotificationRefresh,
    this.onNotificationTap,
    super.key,
  });

  final String title;
  final VoidCallback onMenuPressed;
  final AuthUser? user;
  final VoidCallback? onLogout;
  final AsyncValue<ActiveNotificationState>? notificationState;
  final VoidCallback? onNotificationRefresh;
  final ValueChanged<ActiveNotification>? onNotificationTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onMenuPressed,
            icon: const Icon(Icons.menu),
            tooltip: 'Tampilkan/sembunyikan menu',
            color: AppColors.textSecondary,
          ),
          if (title.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: AutoSizingTitle(text: title)),
          ] else
            const Spacer(),
          if (user != null && notificationState != null) ...[
            Builder(
              builder: (context) => _NotificationButton(
                state: notificationState!,
                onRefresh: onNotificationRefresh!,
                onTap: onNotificationTap!,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          if (user != null) ...[
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  user!.namaLengkap,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Text(
                  user!.roleName,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton(
              onPressed: onLogout,
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Keluar',
              color: AppColors.textSecondary,
            ),
          ] else
            Tooltip(
              message: 'Informasi akun tersedia setelah masuk',
              child: IconButton(
                onPressed: null,
                icon: const Icon(Icons.account_circle_outlined),
                color: AppColors.textSecondary,
                disabledColor: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  const _NotificationButton({
    required this.state,
    required this.onRefresh,
    required this.onTap,
  });

  final AsyncValue<ActiveNotificationState> state;
  final VoidCallback onRefresh;
  final ValueChanged<ActiveNotification> onTap;

  @override
  Widget build(BuildContext context) {
    final count = state.asData?.value.unreadCount ?? 0;
    return PopupMenuButton<void>(
      tooltip: 'Notifikasi',
      offset: const Offset(0, 54),
      onOpened: onRefresh,
      itemBuilder: (context) => [
        PopupMenuItem<void>(
          enabled: false,
          padding: EdgeInsets.zero,
          child: NotificationCenter(
            state: state,
            onRefresh: onRefresh,
            onNotificationTap: (item) {
              Navigator.pop(context);
              onTap(item);
            },
          ),
        ),
      ],
      child: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: const Icon(Icons.notifications_none_rounded),
      ),
    );
  }
}
