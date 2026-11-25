import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/features/dashboard/data/models/dashboard_models.dart';
import 'package:powergym_desktop/features/dashboard/data/repositories/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => DashboardRepository(ref.watch(apiClientProvider)),
);

final dashboardProvider = FutureProvider.autoDispose
    .family<DashboardData, DashboardQuery>(
      (ref, query) => ref
          .watch(dashboardRepositoryProvider)
          .fetch(period: query.period, start: query.start, end: query.end),
    );

class DashboardQuery {
  const DashboardQuery({this.period = 'today', this.start, this.end});

  final String period;
  final String? start;
  final String? end;

  @override
  bool operator ==(Object other) =>
      other is DashboardQuery &&
      other.period == period &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(period, start, end);
}
