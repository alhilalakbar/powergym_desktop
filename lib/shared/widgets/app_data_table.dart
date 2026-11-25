import 'package:flutter/material.dart';

import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/shared/utils/ui_copy.dart';

class AppTableColumn<T> {
  const AppTableColumn({
    required this.label,
    required this.cell,
    this.numeric = false,
    this.width,
    this.alignment,
  });

  final String label;
  final Widget Function(T item, int index) cell;
  final bool numeric;
  final double? width;
  final Alignment? alignment;
}

class AppDataTable<T> extends StatelessWidget {
  const AppDataTable({
    required this.items,
    required this.columns,
    this.onRowHover,
    this.onRowTap,
    this.isRowSelected,
    this.emptyMessage,
    super.key,
  });

  final List<T> items;
  final List<AppTableColumn<T>> columns;
  final ValueChanged<bool>? onRowHover;
  final ValueChanged<T>? onRowTap;
  final bool Function(T item)? isRowSelected;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final contentWidth =
              columns.fold<double>(
                0,
                (sum, column) => sum + (column.width ?? 120),
              ) +
              (columns.length - 1) * 28 +
              40;
          return ClipRect(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: contentWidth < constraints.maxWidth
                    ? constraints.maxWidth
                    : contentWidth,
                child: SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: DataTable(
                    columnSpacing: 28,
                    horizontalMargin: 20,
                    headingRowHeight: 48,
                    dataRowMinHeight: 58,
                    dataRowMaxHeight: 66,
                    dividerThickness: 1,
                    headingRowColor: WidgetStatePropertyAll(
                      Color.lerp(AppColors.surface, AppColors.border, .28),
                    ),
                    dataRowColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.hovered)) {
                        return Color.lerp(
                          AppColors.surface,
                          AppColors.primary,
                          .08,
                        );
                      }
                      return null;
                    }),
                    columns: [
                      for (final column in columns)
                        DataColumn(
                          numeric: column.numeric,
                          label: SizedBox(
                            width: column.width,
                            child: Align(
                              alignment:
                                  column.alignment ??
                                  (column.numeric
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft),
                              child: Text(
                                column.label,
                                textAlign: column.numeric
                                    ? TextAlign.right
                                    : TextAlign.left,
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ),
                        ),
                    ],
                    rows: items.isEmpty && emptyMessage != null
                        ? [
                            DataRow(
                              cells: [
                                DataCell(Text(emptyMessage!)),
                                for (
                                  var index = 1;
                                  index < columns.length;
                                  index++
                                )
                                  const DataCell(SizedBox.shrink()),
                              ],
                            ),
                          ]
                        : [
                            for (var index = 0; index < items.length; index++)
                              DataRow(
                                selected:
                                    isRowSelected?.call(items[index]) ?? false,
                                cells: [
                                  for (final column in columns)
                                    DataCell(
                                      SizedBox(
                                        width: column.width,
                                        child: Align(
                                          alignment:
                                              column.alignment ??
                                              (column.numeric
                                                  ? Alignment.centerRight
                                                  : Alignment.centerLeft),
                                          child: column.cell(
                                            items[index],
                                            index,
                                          ),
                                        ),
                                      ),
                                      onTap: onRowTap == null
                                          ? null
                                          : () => onRowTap!(items[index]),
                                    ),
                                ],
                              ),
                          ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

enum AppStatusBadgeVariant { masterData, payment }

class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge(
    this.status, {
    this.variant = AppStatusBadgeVariant.masterData,
    super.key,
  });

  final String status;
  final AppStatusBadgeVariant variant;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final isPayment = variant == AppStatusBadgeVariant.payment;
    final color = isPayment
        ? switch (normalized) {
            'berhasil' => AppColors.success,
            'pending' => AppColors.warning,
            'menunggu' => AppColors.warning,
            'dibatalkan' => AppColors.error,
            'ditolak' => AppColors.error,
            'disetujui' => AppColors.success,
            'lunas' => AppColors.success,
            _ => AppColors.textSecondary,
          }
        : normalized == 'aktif'
        ? AppColors.success
        : AppColors.textSecondary;
    final label = UiCopy.statusLabel(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        border: Border.all(color: color.withValues(alpha: .55)),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class AppTablePagination extends StatelessWidget {
  const AppTablePagination({
    required this.meta,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });
  final dynamic meta;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            'Halaman ${meta.currentPage} dari ${meta.lastPage}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Halaman sebelumnya',
            child: IconButton(
              onPressed: onPrevious,
              icon: const Icon(Icons.chevron_left),
            ),
          ),
          Tooltip(
            message: 'Halaman berikutnya',
            child: IconButton(
              onPressed: onNext,
              icon: const Icon(Icons.chevron_right),
            ),
          ),
        ],
      ),
    );
  }
}
