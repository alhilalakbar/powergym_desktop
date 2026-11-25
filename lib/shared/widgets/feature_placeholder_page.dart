import 'package:flutter/material.dart';

import 'package:powergym_desktop/core/theme/app_colors.dart';

class FeaturePlaceholderPage extends StatelessWidget {
  const FeaturePlaceholderPage({required this.icon, super.key});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 48, color: AppColors.primary),
        const SizedBox(height: 16),
        Text(
          'Fitur Belum Tersedia',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          'Mohon maaf, fitur ini masih dalam tahap pengembangan.\nSilakan kembali lagi nanti.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}
