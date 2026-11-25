import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/selection/selection_data_source.dart';
import 'package:powergym_desktop/shared/selection/selection_providers.dart';
import 'package:powergym_desktop/shared/selection/selection_query.dart';

Future<T?> showSelectionDialog<T>({
  required BuildContext context,
  required SelectionDataSource<T> source,
}) {
  return showDialog<T>(
    context: context,
    builder: (_) => SelectionDialog<T>(source: source),
  );
}

class SelectionDialog<T> extends ConsumerStatefulWidget {
  const SelectionDialog({required this.source, super.key});

  final SelectionDataSource<T> source;

  @override
  ConsumerState<SelectionDialog<T>> createState() => _SelectionDialogState<T>();
}

class _SelectionDialogState<T> extends ConsumerState<SelectionDialog<T>> {
  final searchController = TextEditingController();
  Timer? debounce;
  int page = 1;
  String search = '';

  SelectionQuery<Object?> get query => SelectionQuery<Object?>(
    source: widget.source as SelectionDataSource<Object?>,
    page: page,
    search: search,
  );

  @override
  void dispose() {
    debounce?.cancel();
    searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        search = value.trim();
        page = 1;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(selectionPageProvider(query));
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.source.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                widget.source.description,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: searchController,
                autofocus: true,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  labelText: widget.source.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () {
                            searchController.clear();
                            _onSearchChanged('');
                            setState(() {});
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(child: _content(context, state)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, AsyncValue<PageResult<Object?>> state) {
    return state.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              error is AppException
                  ? describeException(error)
                  : 'Gagal memuat data.',
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => ref.invalidate(selectionPageProvider(query)),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
      data: (result) {
        final pageResult = result;
        if (pageResult.items.isEmpty) {
          return Center(child: Text(widget.source.emptyMessage));
        }
        final items = pageResult.items.cast<T>();
        return Column(
          children: [
            Expanded(
              child: AppDataTable<T>(
                items: items,
                columns: widget.source.columns(context),
                onRowTap: (item) => Navigator.pop(context, item),
              ),
            ),
            AppTablePagination(
              meta: pageResult.meta,
              onPrevious: pageResult.meta.currentPage > 1
                  ? () => setState(() => page--)
                  : null,
              onNext: pageResult.meta.currentPage < pageResult.meta.lastPage
                  ? () => setState(() => page++)
                  : null,
            ),
          ],
        );
      },
    );
  }
}
