import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/shared/selection/selection_data_source.dart';
import 'package:powergym_desktop/features/master_data/data/models/master_data_models.dart';
import 'package:powergym_desktop/features/membership_transactions/presentation/providers/membership_transaction_providers.dart';
import 'package:powergym_desktop/features/master_data/presentation/providers/master_data_providers.dart';
import 'package:powergym_desktop/features/master_data/presentation/selection/member_selection.dart';
import 'package:powergym_desktop/features/master_data/presentation/selection/membership_package_selection.dart';
import 'package:powergym_desktop/features/master_data/presentation/selection/product_selection.dart';
import 'package:powergym_desktop/features/master_data/presentation/selection/cashier_product_selection.dart';
import 'package:powergym_desktop/features/master_data/presentation/selection/supplier_selection.dart';

final memberSelectionDataSourceProvider =
    Provider<SelectionDataSource<MemberModel>>(
      (ref) =>
          MemberSelectionDataSource(ref.watch(masterDataRepositoryProvider)),
    );

final membershipPackageSelectionDataSourceProvider =
    Provider<SelectionDataSource<MembershipPackageModel>>(
      (ref) => MembershipPackageSelectionDataSource(
        ref.watch(membershipTransactionRepositoryProvider),
      ),
    );

final productSelectionDataSourceProvider =
    Provider<SelectionDataSource<ProductModel>>(
      (ref) =>
          ProductSelectionDataSource(ref.watch(masterDataRepositoryProvider)),
    );

final cashierProductSelectionDataSourceProvider =
    Provider<SelectionDataSource<ProductModel>>(
      (ref) => CashierProductSelectionDataSource(
        ref.watch(masterDataRepositoryProvider),
      ),
    );

final supplierSelectionDataSourceProvider =
    Provider<SelectionDataSource<SupplierModel>>(
      (ref) =>
          SupplierSelectionDataSource(ref.watch(masterDataRepositoryProvider)),
    );
