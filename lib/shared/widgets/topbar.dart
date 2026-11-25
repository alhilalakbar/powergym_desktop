import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../features/authentication/domain/auth_user.dart';

class Topbar extends StatelessWidget {
  const Topbar({
    required this.title,
    required this.onMenuPressed,
    this.user,
    this.onLogout,
    super.key,
  });

  final String title;
  final VoidCallback onMenuPressed;
  final AuthUser? user;
  final VoidCallback? onLogout;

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
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
          ] else
            const Spacer(),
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
