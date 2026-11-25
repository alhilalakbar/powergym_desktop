import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:powergym_desktop/core/navigation/app_navigation.dart';
import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/core/theme/app_spacing.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/shared/widgets/sidebar_navigation_item.dart';

class PersistentSidebar extends ConsumerStatefulWidget {
  const PersistentSidebar({
    required this.selectedItem,
    required this.onItemSelected,
    required this.compact,
    super.key,
  });

  final String selectedItem;
  final ValueChanged<String> onItemSelected;
  final bool compact;

  @override
  ConsumerState<PersistentSidebar> createState() => _PersistentSidebarState();
}

class _PersistentSidebarState extends ConsumerState<PersistentSidebar> {
  final expanded = <String>{'WORKSPACE', 'MASTER DATA', 'MEMBERSHIP'};

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final role = ref.watch(authControllerProvider).user?.navigationRole;
    final items = role == null
        ? const <NavigationItemData>[]
        : AppNavigation.forRole(role);
    return Material(
      color: AppColors.sidebar,
      child: SafeArea(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: widget.compact ? 88 : 350,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? AppSpacing.sm : AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Brand(compact: widget.compact),
              const SizedBox(height: AppSpacing.xl),
              Expanded(
                child: ListView(
                  children: [
                    if (widget.compact)
                      for (final item in items)
                        SidebarNavigationItem(
                          icon: item.icon,
                          label: item.label,
                          selected: widget.selectedItem == item.label,
                          compact: true,
                          onTap: () {
                            widget.onItemSelected(item.label);
                            context.go(item.routePath);
                          },
                        )
                    else
                      for (final entry in _groupItems(items).entries)
                        _NavigationGroup(
                          label: entry.key,
                          items: entry.value,
                          expanded: expanded.contains(entry.key),
                          onToggle: () => setState(
                            () => expanded.contains(entry.key)
                                ? expanded.remove(entry.key)
                                : expanded.add(entry.key),
                          ),
                          selectedItem: widget.selectedItem,
                          onSelected: (item) {
                            widget.onItemSelected(item.label);
                            context.go(item.routePath);
                          },
                        ),
                  ],
                ),
              ),
              if (!widget.compact)
                Text(
                  'POWER GYM DESKTOP',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 1.1,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, List<NavigationItemData>> _groupItems(
    List<NavigationItemData> items,
  ) {
    const order = [
      'WORKSPACE',
      'MASTER DATA',
      'MEMBERSHIP',
      'TRANSAKSI & OPERASIONAL',
      'LAPORAN',
      'SISTEM',
    ];
    final groups = <String, List<NavigationItemData>>{
      for (final name in order) name: [],
    };
    for (final item in items) {
      final group = switch (item.key) {
        NavigationKey.dashboard => 'WORKSPACE',
        NavigationKey.categories ||
        NavigationKey.products ||
        NavigationKey.suppliers ||
        NavigationKey.members ||
        NavigationKey.memberships => 'MASTER DATA',
        NavigationKey.membershipHistory ||
        NavigationKey.payments ||
        NavigationKey.checkIns ||
        NavigationKey.rfid => 'MEMBERSHIP',
        NavigationKey.recycleBin ||
        NavigationKey.users ||
        NavigationKey.settings => 'SISTEM',
        NavigationKey.reports ||
        NavigationKey.revenueReports ||
        NavigationKey.membershipReports ||
        NavigationKey.inventoryReports ||
        NavigationKey.purchaseReports ||
        NavigationKey.checkinReports ||
        NavigationKey.visitReports => 'LAPORAN',
        _ => 'TRANSAKSI & OPERASIONAL',
      };
      groups[group]!.add(item);
    }
    groups.removeWhere((_, value) => value.isEmpty);
    return groups;
  }
}

class _NavigationGroup extends StatelessWidget {
  const _NavigationGroup({
    required this.label,
    required this.items,
    required this.expanded,
    required this.onToggle,
    required this.selectedItem,
    required this.onSelected,
  });
  final String label;
  final List<NavigationItemData> items;
  final bool expanded;
  final VoidCallback onToggle;
  final String selectedItem;
  final ValueChanged<NavigationItemData> onSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            children: [
              Icon(_icon, size: 17, color: AppColors.textSecondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                expanded ? Icons.expand_less : Icons.expand_more,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
      if (expanded)
        ...items.map(
          (item) => SidebarNavigationItem(
            icon: item.icon,
            label: item.label,
            selected: selectedItem == item.label,
            onTap: () => onSelected(item),
          ),
        ),
    ],
  );

  IconData get _icon => switch (label) {
    'WORKSPACE' => Icons.grid_view_rounded,
    'MASTER DATA' => Icons.inventory_2_outlined,
    'MEMBERSHIP' => Icons.people_outline_rounded,
    'SISTEM' => Icons.settings_outlined,
    'LAPORAN' => Icons.assessment_outlined,
    _ => Icons.receipt_long_outlined,
  };
}

class _Brand extends StatelessWidget {
  const _Brand({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final logo = Image.asset(
      'assets/images/power_gym_logo.png',
      width: compact ? 48 : 168,
      height: compact ? 48 : 72,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => const _LogoFallback(),
    );

    return Align(
      alignment: compact ? Alignment.center : Alignment.centerLeft,
      child: logo,
    );
  }
}

class _LogoFallback extends StatelessWidget {
  const _LogoFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      child: const Text(
        'P',
        style: TextStyle(
          color: AppColors.background,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
