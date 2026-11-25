import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_state.dart';
import 'package:powergym_desktop/features/authentication/presentation/pages/login_page.dart';
import 'package:powergym_desktop/features/authentication/presentation/pages/mandatory_password_change_page.dart';
import 'package:powergym_desktop/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:powergym_desktop/features/master_data/presentation/pages/master_data_page.dart';
import 'package:powergym_desktop/features/packages/presentation/pages/packages_page.dart';
import 'package:powergym_desktop/features/members/presentation/pages/members_page.dart';
import 'package:powergym_desktop/core/navigation/app_navigation.dart';
import 'package:powergym_desktop/features/recycle_bin/presentation/pages/recycle_bin_page.dart';
import 'package:powergym_desktop/features/membership_transactions/presentation/pages/membership_payments_page.dart';
import 'package:powergym_desktop/features/opening_stock/presentation/pages/opening_stock_page.dart';
import 'package:powergym_desktop/features/purchasing/requests/presentation/pages/purchase_requests_page.dart';
import 'package:powergym_desktop/features/purchasing/stock_purchases/presentation/pages/stock_purchase_detail_page.dart';
import 'package:powergym_desktop/features/purchasing/stock_purchases/presentation/pages/stock_purchases_page.dart';
import 'package:powergym_desktop/features/purchasing/receipts/presentation/pages/receiving_page.dart';
import 'package:powergym_desktop/features/purchasing_reports/presentation/pages/purchasing_report_detail_page.dart';
import 'package:powergym_desktop/features/purchasing_reports/presentation/pages/purchasing_reports_page.dart';
import 'package:powergym_desktop/features/reports/presentation/pages/reports_page.dart';
import 'package:powergym_desktop/features/reports/presentation/pages/report_module_pages.dart';
import 'package:powergym_desktop/features/sales/presentation/pages/sales_page.dart';
import 'package:powergym_desktop/features/member_checkin/presentation/pages/member_checkin_page.dart';
import 'package:powergym_desktop/features/member_checkin/presentation/pages/member_checkin_history_page.dart';
import 'package:powergym_desktop/features/rfid_management/presentation/pages/rfid_management_page.dart';
import 'package:powergym_desktop/features/visits/presentation/pages/visits_page.dart';
import 'package:powergym_desktop/features/user_management/presentation/pages/user_management_page.dart';
import 'package:powergym_desktop/features/settings/presentation/pages/settings_page.dart';
import 'package:powergym_desktop/features/member_status/presentation/pages/member_status_page.dart';
import 'package:powergym_desktop/core/navigation/widgets/application_shell.dart';
import 'package:powergym_desktop/shared/widgets/feature_placeholder_page.dart';
import 'package:powergym_desktop/core/router/auth_router_refresh_notifier.dart';

const dashboardRoutePath = '/dashboard';
const mandatoryPasswordChangeRoutePath = '/mandatory-password-change';

String? authRedirect({required AuthState auth, required String location}) {
  if (auth.status == AuthStatus.initializing) {
    return location == '/auth-loading' ? null : '/auth-loading';
  }
  if (auth.status == AuthStatus.error &&
      auth.errorContext == AuthErrorContext.session) {
    return location == '/auth-loading' ? null : '/auth-loading';
  }
  if (!auth.isAuthenticated) {
    return location == '/login' ? null : '/login';
  }
  if (auth.user?.mustChangePassword == true) {
    return location == mandatoryPasswordChangeRoutePath
        ? null
        : mandatoryPasswordChangeRoutePath;
  }
  if (location == mandatoryPasswordChangeRoutePath) {
    return dashboardRoutePath;
  }
  if (location == '/login' || location == '/auth-loading' || location == '/') {
    return dashboardRoutePath;
  }
  return null;
}

GoRouter createAppRouter(Ref ref) {
  final refreshNotifier = AuthRouterRefreshNotifier();
  ref.onDispose(refreshNotifier.dispose);
  ref.listen(authControllerProvider, (_, next) => refreshNotifier.refresh());

  return GoRouter(
    initialLocation: '/auth-loading',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;
      final redirect = authRedirect(auth: auth, location: location);
      if (redirect != null) return redirect;
      final role = auth.user?.navigationRole;
      final item = AppNavigation.allItems
          .where(
            (item) =>
                item.routePath == location ||
                location.startsWith('${item.routePath}/'),
          )
          .firstOrNull;
      if (item != null && role != null && !item.allowedRoles.contains(role)) {
        return dashboardRoutePath;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/auth-loading',
        name: 'auth-loading',
        builder: (context, state) => const AuthLoadingPage(),
      ),
      GoRoute(
        path: mandatoryPasswordChangeRoutePath,
        name: 'mandatory-password-change',
        builder: (context, state) => const MandatoryPasswordChangePage(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            ApplicationShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: dashboardRoutePath,
            name: 'dashboard',
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            path: '/categories',
            builder: (context, state) =>
                const MasterDataPage(kind: 'categories'),
          ),
          GoRoute(
            path: '/members',
            builder: (context, state) => const MembersPage(),
          ),
          GoRoute(
            path: '/users',
            builder: (context, state) => const UserManagementPage(),
          ),
          GoRoute(
            path: '/recycle-bin',
            builder: (context, state) => const RecycleBinPage(),
          ),
          GoRoute(
            path: '/memberships',
            builder: (context, state) => const MembershipPackagesPage(),
          ),
          GoRoute(
            path: '/membership-payments',
            builder: (context, state) => const MembershipPaymentsPage(),
          ),
          GoRoute(
            path: '/member-status',
            builder: (context, state) => const MemberStatusPage(),
          ),
          GoRoute(
            path: '/product-sales',
            builder: (context, state) => const SalesPage(),
          ),
          GoRoute(
            path: '/member-visits',
            builder: (context, state) => const MemberCheckinPage(),
          ),
          GoRoute(
            path: '/member-checkin-history',
            builder: (context, state) => const MemberCheckinHistoryPage(),
          ),
          GoRoute(
            path: '/rfid-cards',
            builder: (context, state) => const RfidManagementPage(),
          ),
          GoRoute(
            path: '/non-member-visits',
            builder: (context, state) => const VisitsPage(),
          ),
          GoRoute(
            path: '/products',
            builder: (context, state) => const MasterDataPage(kind: 'products'),
          ),
          GoRoute(
            path: '/suppliers',
            builder: (context, state) =>
                const MasterDataPage(kind: 'suppliers'),
          ),
          GoRoute(
            path: '/opening-stock',
            builder: (context, state) => const OpeningStockPage(),
          ),
          GoRoute(
            path: '/purchase-requests',
            builder: (context, state) => const PurchaseRequestsPage(),
          ),
          GoRoute(
            path: '/stock-purchases',
            builder: (context, state) => const StockPurchasesPage(),
            routes: [
              GoRoute(
                path: ':purchaseId',
                builder: (context, state) => StockPurchaseDetailPage(
                  purchaseId:
                      int.tryParse(state.pathParameters['purchaseId'] ?? '') ??
                      0,
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/receiving',
            builder: (context, state) => const ReceivingPage(),
          ),
          GoRoute(
            path: '/reports',
            builder: (context, state) => const ReportsPage(),
          ),
          GoRoute(
            path: '/reports/sales',
            builder: (context, state) => const SalesReportPage(),
          ),
          GoRoute(
            path: '/reports/revenue',
            builder: (context, state) => const RevenueReportPage(),
          ),
          GoRoute(
            path: '/reports/membership',
            builder: (context, state) => const MembershipReportPage(),
          ),
          GoRoute(
            path: '/reports/inventory',
            builder: (context, state) => const InventoryReportPage(),
          ),
          GoRoute(
            path: '/reports/checkins',
            builder: (context, state) => const CheckinReportPage(),
          ),
          GoRoute(
            path: '/reports/visits',
            builder: (context, state) => const VisitReportPage(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsPage(),
          ),
          GoRoute(
            path: '/reports/purchases',
            builder: (context, state) => const PurchasingReportsPage(),
            routes: [
              GoRoute(
                path: ':purchaseId',
                builder: (context, state) => PurchasingReportDetailPage(
                  purchaseId:
                      int.tryParse(state.pathParameters['purchaseId'] ?? '') ??
                      0,
                ),
              ),
            ],
          ),
          for (final item in AppNavigation.allItems.where(
            (item) => !item.isImplemented,
          ))
            GoRoute(
              path: item.routePath,
              builder: (context, state) =>
                  FeaturePlaceholderPage(icon: item.icon),
            ),
        ],
      ),
    ],
    errorBuilder: (context, state) => const _NotFoundPage(),
  );
}

class AuthLoadingPage extends ConsumerWidget {
  const AuthLoadingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authControllerProvider);
    return Scaffold(
      body: Center(
        child: state.status == AuthStatus.error
            ? _AuthErrorContent(state: state)
            : const CircularProgressIndicator(),
      ),
    );
  }
}

class _AuthErrorContent extends ConsumerWidget {
  const _AuthErrorContent({required this.state});

  final AuthState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final error = state.error;
    final message = _sessionErrorMessage(error);
    final unauthorized = error is UnauthorizedException;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: unauthorized
              ? () =>
                    ref.read(authControllerProvider.notifier).continueToLogin()
              : () =>
                    ref.read(authControllerProvider.notifier).restoreSession(),
          child: Text(unauthorized ? 'Masuk kembali' : 'Coba lagi'),
        ),
      ],
    );
  }
}

String _sessionErrorMessage(Object? error) {
  if (error is UnauthorizedException) {
    return 'Sesi tidak valid. Silakan masuk kembali.';
  }
  if (error is NetworkException) return 'Tidak dapat terhubung ke server';
  if (error is TimeoutException) return 'Waktu koneksi habis';
  if (error is ServerException) return 'Terjadi kesalahan pada server';
  if (error is MalformedResponseException) {
    return 'Server mengembalikan respons yang tidak valid';
  }
  if (error is AppException) return error.message;
  return 'Sesi tidak dapat diverifikasi';
}

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(
          'Halaman tidak ditemukan',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    );
  }
}
