import 'package:flutter/material.dart';

import 'package:powergym_desktop/core/theme/app_colors.dart';

class PurchaseStatusBadge extends StatelessWidget {
  const PurchaseStatusBadge(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'dipesan' || 'selesai_diterima' || 'lunas' => AppColors.success,
      'diterima_sebagian' => AppColors.info,
      'dibatalkan' => AppColors.error,
      _ => AppColors.warning,
    };
    final label = switch (status) {
      'belum_diterima' => 'BELUM DITERIMA',
      'diterima_sebagian' => 'DITERIMA SEBAGIAN',
      'selesai_diterima' => 'SELESAI DITERIMA',
      'belum_lunas' => 'BELUM LUNAS',
      'draft' => 'DRAFT',
      'dipesan' => 'DIPESAN',
      'dibatalkan' => 'DIBATALKAN',
      _ => status.replaceAll('_', ' ').toUpperCase(),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        border: Border.all(color: color.withValues(alpha: .55)),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
