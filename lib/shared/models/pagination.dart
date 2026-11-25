class PaginationMeta {
  const PaginationMeta({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
  });

  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  factory PaginationMeta.fromJson(Object? value) {
    final map = (value as Map?)?.cast<String, dynamic>() ?? const {};
    return PaginationMeta(
      currentPage: (map['current_page'] as num?)?.toInt() ?? 1,
      perPage: (map['per_page'] as num?)?.toInt() ?? 20,
      total: (map['total'] as num?)?.toInt() ?? 0,
      lastPage: (map['last_page'] as num?)?.toInt() ?? 1,
    );
  }
}

class PageResult<T> {
  const PageResult(this.items, this.meta);

  final List<T> items;
  final PaginationMeta meta;

  PageResult<R> cast<R>() => PageResult<R>(items.cast<R>(), meta);
}
