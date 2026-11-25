import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/features/user_management/data/repositories/user_management_repository.dart';

final userManagementRepositoryProvider = Provider<UserManagementRepository>(
  (ref) => UserManagementRepository(ref.watch(apiClientProvider)),
);
