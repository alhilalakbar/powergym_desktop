import 'package:flutter/material.dart';

import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/core/theme/app_spacing.dart';

class SidebarNavigationItem extends StatelessWidget {
  const SidebarNavigationItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
    this.enabled = true,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AppColors.primary
        : enabled
        ? AppColors.textSecondary
        : AppColors.textSecondary.withValues(alpha: 0.45);

    final navigationContent = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Material(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          focusColor: AppColors.primary.withValues(alpha: 0.16),
          hoverColor: AppColors.primary.withValues(alpha: 0.08),
          child: Semantics(
            button: true,
            selected: selected,
            enabled: enabled,
            label: label,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              decoration: selected
                  ? const BoxDecoration(
                      border: Border(
                        left: BorderSide(color: AppColors.primary, width: 3),
                      ),
                    )
                  : null,
              child: Row(
                children: [
                  Icon(icon, color: color, size: 20),
                  if (!compact) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(color: color),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return compact
        ? Tooltip(message: label, child: navigationContent)
        : navigationContent;
  }
}
