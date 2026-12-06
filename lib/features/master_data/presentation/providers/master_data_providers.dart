import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/features/master_data/data/repositories/master_data_repository.dart';

final masterDataRepositoryProvider = Provider<MasterDataRepository>(
  (ref) => MasterDataRepository(ref.watch(apiClientProvider)),
);
