import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/presentation/auth_providers.dart';
import '../../core/navigation/app_navigation.dart';
import 'persistent_sidebar.dart';
import 'topbar.dart';

class ApplicationShell extends ConsumerStatefulWidget {
  const ApplicationShell({
    required this.child,
    required this.location,
    super.key,
  });

  final Widget child;
  final String location;

  @override
  ConsumerState<ApplicationShell> createState() => _ApplicationShellState();
}

class _ApplicationShellState extends ConsumerState<ApplicationShell> {
  bool sidebarOpen = true;
  @override
  Widget build(BuildContext context) {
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
    '/opening-stock' => 'Stok Awal',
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
