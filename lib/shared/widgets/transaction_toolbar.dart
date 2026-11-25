import 'package:flutter/material.dart';

import 'package:powergym_desktop/core/theme/app_spacing.dart';

class TransactionToolbar extends StatelessWidget {
  const TransactionToolbar({
    this.leading,
    this.filters = const <Widget>[],
    this.search,
    this.center,
    super.key,
  });

  final Widget? leading;
  final List<Widget> filters;
  final Widget? search;
  final Widget? center;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final controls = <Widget>[
        ?leading,
        if (filters.isNotEmpty)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: filters,
          ),
      ];

      final oneLine = constraints.maxWidth >= 1400;
      if (oneLine) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ...controls,
            if (center != null) ...[const Spacer(), center!, const Spacer()],
            if (center == null && search != null) const Spacer(),
            if (search != null) SizedBox(width: 300, child: search),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [...controls, ?center],
          ),
          if (search != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [SizedBox(width: 280, child: search)],
            ),
          ],
        ],
      );
    },
  );
}
