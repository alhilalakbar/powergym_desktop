import 'package:powergym_desktop/shared/selection/selection_data_source.dart';

class SelectionQuery<T> {
  const SelectionQuery({
    required this.source,
    required this.page,
    required this.search,
  });

  final SelectionDataSource<T> source;
  final int page;
  final String search;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SelectionQuery<T> &&
            identical(other.source, source) &&
            other.page == page &&
            other.search == search;
  }

  @override
  int get hashCode => Object.hash(source, page, search);
}
