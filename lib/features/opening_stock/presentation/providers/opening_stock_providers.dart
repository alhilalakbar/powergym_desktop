import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/network/network_providers.dart';
import 'package:powergym_desktop/features/opening_stock/data/repositories/opening_stock_repository.dart';

final openingStockRepositoryProvider = Provider(
  (ref) => OpeningStockRepository(ref.watch(apiClientProvider)),
);
