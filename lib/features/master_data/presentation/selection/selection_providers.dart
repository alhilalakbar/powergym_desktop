import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/selection/selection_data_source.dart';
import '../../data/master_data_models.dart';

import '../../../membership_transactions/presentation/membership_transaction_providers.dart';
import '../master_data_providers.dart';
import 'member_selection.dart';
import 'membership_package_selection.dart';
import 'product_selection.dart';
import 'cashier_product_selection.dart';
import 'supplier_selection.dart';

final memberSelectionDataSourceProvider = Provider<MemberSelectionDataSource>(
  (ref) => MemberSelectionDataSource(ref.watch(masterDataRepositoryProvider)),
);

final membershipPackageSelectionDataSourceProvider =
    Provider<MembershipPackageSelectionDataSource>(
      (ref) => MembershipPackageSelectionDataSource(
        ref.watch(membershipTransactionRepositoryProvider),
      ),
    );

final productSelectionDataSourceProvider = Provider<ProductSelectionDataSource>(
  (ref) => ProductSelectionDataSource(ref.watch(masterDataRepositoryProvider)),
);

final cashierProductSelectionDataSourceProvider =
    Provider<CashierProductSelectionDataSource>(
      (ref) => CashierProductSelectionDataSource(
        ref.watch(masterDataRepositoryProvider),
      ),
    );

final supplierSelectionDataSourceProvider =
    Provider<SelectionDataSource<SupplierModel>>(
      (ref) =>
          SupplierSelectionDataSource(ref.watch(masterDataRepositoryProvider)),
    );
