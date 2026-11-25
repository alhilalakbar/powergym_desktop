import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../data/dashboard_models.dart';
import '../data/dashboard_repository.dart';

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
