import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../data/opening_stock_repository.dart';

final openingStockRepositoryProvider = Provider(
  (ref) => OpeningStockRepository(ref.watch(apiClientProvider)),
);
