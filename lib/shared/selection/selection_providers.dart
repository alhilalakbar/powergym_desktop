import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/shared/selection/selection_query.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';

final selectionPageProvider = FutureProvider.autoDispose
    .family<PageResult<Object?>, SelectionQuery<Object?>>((ref, query) {
      return query.source
          .load(page: query.page, search: query.search)
          .then((result) => result.cast<Object?>());
    });
