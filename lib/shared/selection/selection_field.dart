import 'package:flutter/material.dart';

import 'package:powergym_desktop/shared/selection/selection_data_source.dart';
import 'package:powergym_desktop/shared/selection/selection_dialog.dart';

class SelectionField<T> extends StatefulWidget {
  const SelectionField({
    required this.label,
    required this.source,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.validator,
    super.key,
  });

  final String label;
  final SelectionDataSource<T> source;
  final T? value;
  final ValueChanged<T?> onChanged;
  final bool enabled;
  final FormFieldValidator<T>? validator;

  @override
  State<SelectionField<T>> createState() => _SelectionFieldState<T>();
}

class _SelectionFieldState<T> extends State<SelectionField<T>> {
  final fieldKey = GlobalKey<FormFieldState<T>>();

  @override
  void didUpdateWidget(covariant SelectionField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) fieldKey.currentState?.didChange(widget.value);
      });
    }
  }

  Future<void> _select(FormFieldState<T> field) async {
    final selected = await showSelectionDialog<T>(
      context: context,
      source: widget.source,
    );
    if (!mounted || selected == null) return;
    field.didChange(selected);
    widget.onChanged(selected);
  }

  @override
  Widget build(BuildContext context) {
    return FormField<T>(
      key: fieldKey,
      initialValue: widget.value,
      validator: widget.validator,
      builder: (field) {
        final selected = field.value;
        final selectedText = selected == null
            ? null
            : widget.source.selectedLabel(selected);
        return InkWell(
          onTap: widget.enabled ? () => _select(field) : null,
          borderRadius: BorderRadius.circular(4),
          child: InputDecorator(
            isEmpty: selectedText == null,
            decoration: InputDecoration(
              labelText: widget.label,
              hintText: selectedText == null ? 'Pilih ${widget.label}' : null,
              errorText: field.errorText,
              enabled: widget.enabled,
              suffixIcon: const Icon(Icons.search),
            ),
            child: selectedText == null ? null : Text(selectedText),
          ),
        );
      },
    );
  }
}
