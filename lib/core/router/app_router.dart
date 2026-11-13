import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../exceptions/app_exception.dart';
import '../../features/authentication/presentation/auth_providers.dart';
import '../../features/authentication/presentation/auth_state.dart';
import '../../features/authentication/presentation/login_page.dart';
import '../../features/authentication/presentation/mandatory_password_change_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/master_data/presentation/master_data_page.dart';
import '../../features/master_data/presentation/membership_packages_page.dart';
import '../../features/master_data/presentation/members_page.dart';
import '../navigation/app_navigation.dart';
import '../../features/master_data/presentation/recycle_bin_page.dart';
import '../../features/membership_transactions/presentation/membership_payments_page.dart';
import '../../features/opening_stock/presentation/opening_stock_page.dart';
import '../../features/purchasing/presentation/purchase_requests_page.dart';
import '../../features/purchasing/presentation/stock_purchase_detail_page.dart';
import '../../features/purchasing/presentation/stock_purchases_page.dart';
import '../../features/purchasing/presentation/receiving_page.dart';
import '../../features/purchasing_reports/presentation/purchasing_report_detail_page.dart';
import '../../features/purchasing_reports/presentation/purchasing_reports_page.dart';
import '../../features/reports/presentation/reports_page.dart';
import '../../features/sales/presentation/sales_page.dart';
import '../../features/member_checkin/presentation/member_checkin_page.dart';
import '../../features/member_checkin/presentation/member_checkin_history_page.dart';
import '../../features/rfid_management/presentation/rfid_management_page.dart';
import '../../features/visits/presentation/visits_page.dart';
import '../../features/user_management/presentation/user_management_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../shared/widgets/application_shell.dart';
import '../../shared/widgets/feature_placeholder_page.dart';
import 'auth_router_refresh_notifier.dart';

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
            builder: (context, state) => const ReportsPage(
              initialTab: ReportTab.transactions,
              singleTab: true,
            ),
          ),
          GoRoute(
            path: '/reports/revenue',
            builder: (context, state) => const ReportsPage(
              initialTab: ReportTab.summary,
              singleTab: true,
            ),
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
