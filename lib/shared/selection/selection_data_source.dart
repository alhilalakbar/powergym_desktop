import 'package:flutter/material.dart';

import 'package:powergym_desktop/shared/models/pagination.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';

/// Supplies one server-side page to a reusable entity selection dialog.
abstract interface class SelectionDataSource<T> {
  String get title;
  String get description;
  String get searchHint;
  String get emptyMessage;

  Future<PageResult<T>> load({required int page, required String search});

  List<AppTableColumn<T>> columns(BuildContext context);

  String selectedLabel(T item);
}
