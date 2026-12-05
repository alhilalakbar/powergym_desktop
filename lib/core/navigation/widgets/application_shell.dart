import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';

import 'package:go_router/go_router.dart';

import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_state.dart';
import 'package:powergym_desktop/features/notifications/data/models/active_notification_models.dart';
import 'package:powergym_desktop/features/notifications/presentation/providers/active_notification_providers.dart';
import 'package:powergym_desktop/core/navigation/app_navigation.dart';
import 'package:powergym_desktop/core/navigation/widgets/persistent_sidebar.dart';
import 'package:powergym_desktop/core/navigation/widgets/topbar.dart';

class ApplicationShell extends ConsumerStatefulWidget {
  const ApplicationShell({
    required this.child,
    required this.location,
    this.notificationPollingInterval = const Duration(seconds: 45),
    super.key,
  });

  final Widget child;
  final String location;
  final Duration notificationPollingInterval;

  @override
  ConsumerState<ApplicationShell> createState() => _ApplicationShellState();
}

class _ApplicationShellState extends ConsumerState<ApplicationShell>
    with WidgetsBindingObserver {
  bool sidebarOpen = true;
  Timer? _notificationTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual(authControllerProvider, (_, next) => _syncPolling(next));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncPolling(ref.read(authControllerProvider));
    });
  }

  @override
  void dispose() {
    _notificationTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _syncPolling(AuthState auth) {
    _notificationTimer?.cancel();
    _notificationTimer = null;
    final role = auth.user?.navigationRole;
    if (!auth.isAuthenticated ||
        (role != NavigationRole.owner && role != NavigationRole.admin)) {
      return;
    }
    final controller = ref.read(activeNotificationControllerProvider.notifier);
    controller.refresh();
    _notificationTimer = Timer.periodic(
      widget.notificationPollingInterval,
      (_) => ref.read(activeNotificationControllerProvider.notifier).refresh(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final auth = ref.read(authControllerProvider);
      final role = auth.user?.navigationRole;
      if (auth.isAuthenticated &&
          (role == NavigationRole.owner || role == NavigationRole.admin)) {
        ref.read(activeNotificationControllerProvider.notifier).refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final notifications = ref.watch(activeNotificationControllerProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 1000 || !sidebarOpen;

        return Scaffold(
          body: Row(
            children: [
              if (sidebarOpen)
                PersistentSidebar(
                  selectedItem: _labelForLocation(widget.location),
                  compact: compact,
                  onItemSelected: (item) {},
                ),
              Expanded(
                child: Column(
                  children: [
                    Topbar(
                      title: _topbarTitle(widget.location),
                      onMenuPressed: () =>
                          setState(() => sidebarOpen = !sidebarOpen),
                      user: ref.watch(authControllerProvider).user,
                      notificationState:
                          auth.user?.navigationRole == NavigationRole.kasir
                          ? null
                          : notifications,
                      onNotificationRefresh: () => ref
                          .read(activeNotificationControllerProvider.notifier)
                          .refresh(),
                      onNotificationTap: _openNotification,
                      onLogout: () =>
                          ref.read(authControllerProvider.notifier).logout(),
                    ),
                    Expanded(child: widget.child),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openNotification(ActiveNotification item) {
    if (item.type == 'stock_minimum') {
      ref.read(activeNotificationControllerProvider.notifier).markRead(item);
      context.go('/products');
      return;
    }
    context.go('/purchase-requests?openRequestId=${item.entityId}');
  }

  String _labelForLocation(String location) => switch (location) {
    '/products' => 'Produk',
    '/categories' => 'Kategori Produk',
    '/suppliers' => 'Supplier',
    '/members' => 'Member',
    '/users' => 'Manajemen Pengguna',
    '/memberships' => 'Paket Membership',
    '/membership-payments' => 'Pembayaran Membership',
    '/member-visits' => 'Kunjungan Member',
    '/rfid-cards' => 'Kartu RFID',
    '/member-checkin-history' => 'Riwayat Check In Member',
    '/non-member-visits' => 'Kunjungan Non-Member',
    '/recycle-bin' => 'Recycle Bin',
    '/purchase-requests' => 'Permintaan Pembelian',
    '/stock-purchases' => 'Pembelian Stok',
    '/receiving' => 'Penerimaan Barang',
    '/reports/purchases' => 'Laporan Pembelian Stok',
    _ => _activeNavigationItem(location)?.label ?? 'Dashboard',
  };

  String _topbarTitle(String location) => switch (location) {
    _ => _labelForLocation(location),
  };

  NavigationItemData? _activeNavigationItem(String location) {
    final matches = AppNavigation.allItems.where(
      (item) =>
          location == item.routePath ||
          location.startsWith('${item.routePath}/'),
    );
    return matches.isEmpty
        ? null
        : matches.reduce(
            (current, candidate) =>
                candidate.routePath.length > current.routePath.length
                ? candidate
                : current,
          );
  }
}
