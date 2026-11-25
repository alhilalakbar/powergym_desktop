import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/core/theme/app_spacing.dart';

enum FeedbackDialogType { success, error, warning, information, confirmation }

enum FeedbackDialogAction { confirm, cancel }

abstract final class AppFeedback {
  static Future<void> showSuccess(
    BuildContext context, {
    required String title,
    required String message,
    String actionLabel = 'Mengerti',
  }) => _show(
    context,
    type: FeedbackDialogType.success,
    title: title,
    message: message,
    primaryLabel: actionLabel,
  );

  static Future<void> showError(
    BuildContext context, {
    required String title,
    required String message,
    String actionLabel = 'Mengerti',
    String? retryLabel,
    VoidCallback? onRetry,
  }) {
    if ((retryLabel == null) != (onRetry == null)) {
      throw ArgumentError('retryLabel dan onRetry harus digunakan bersama.');
    }
    return _show(
      context,
      type: FeedbackDialogType.error,
      title: title,
      message: message,
      primaryLabel: retryLabel ?? actionLabel,
      onPrimary: onRetry,
      secondaryLabel: retryLabel == null ? null : actionLabel,
    );
  }

  static Future<void> showException(
    BuildContext context, {
    required String title,
    required Object error,
    String actionLabel = 'Mengerti',
    String? retryLabel,
    VoidCallback? onRetry,
  }) => showError(
    context,
    title: title,
    message: describeException(error),
    actionLabel: actionLabel,
    retryLabel: retryLabel,
    onRetry: onRetry,
  );

  static Future<void> showWarning(
    BuildContext context, {
    required String title,
    required String message,
    String actionLabel = 'Mengerti',
  }) => _show(
    context,
    type: FeedbackDialogType.warning,
    title: title,
    message: message,
    primaryLabel: actionLabel,
  );

  static Future<void> showInformation(
    BuildContext context, {
    required String title,
    required String message,
    String actionLabel = 'Mengerti',
  }) => _show(
    context,
    type: FeedbackDialogType.information,
    title: title,
    message: message,
    primaryLabel: actionLabel,
  );

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String cancelLabel = 'Batal',
    String confirmLabel = 'Konfirmasi',
    bool destructive = false,
  }) async =>
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _FeedbackDialog(
          type: FeedbackDialogType.confirmation,
          title: title,
          message: message,
          primaryLabel: confirmLabel,
          secondaryLabel: cancelLabel,
          destructive: destructive,
          autofocusSecondary: destructive,
        ),
      ) ??
      false;

  static Future<void> _show(
    BuildContext context, {
    required FeedbackDialogType type,
    required String title,
    required String message,
    required String primaryLabel,
    String? secondaryLabel,
    VoidCallback? onPrimary,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _FeedbackDialog(
        type: type,
        title: title,
        message: message,
        primaryLabel: primaryLabel,
        secondaryLabel: secondaryLabel,
        onPrimary: onPrimary,
      ),
    );
  }
}

class _FeedbackDialog extends StatelessWidget {
  const _FeedbackDialog({
    required this.type,
    required this.title,
    required this.message,
    required this.primaryLabel,
    this.secondaryLabel,
    this.onPrimary,
    this.destructive = false,
    this.autofocusSecondary = false,
  });

  final FeedbackDialogType type;
  final String title;
  final String message;
  final String primaryLabel;
  final String? secondaryLabel;
  final VoidCallback? onPrimary;
  final bool destructive;
  final bool autofocusSecondary;

  Color _color(BuildContext context) => switch (type) {
    FeedbackDialogType.success => AppColors.success,
    FeedbackDialogType.error => Theme.of(context).colorScheme.error,
    FeedbackDialogType.warning => AppColors.warning,
    FeedbackDialogType.information => AppColors.info,
    FeedbackDialogType.confirmation =>
      destructive ? AppColors.warning : AppColors.primary,
  };

  IconData get _icon => switch (type) {
    FeedbackDialogType.success => Icons.check_circle_outline,
    FeedbackDialogType.error => Icons.error_outline,
    FeedbackDialogType.warning => Icons.warning_amber_outlined,
    FeedbackDialogType.information => Icons.info_outline,
    FeedbackDialogType.confirmation => Icons.help_outline,
  };

  @override
  Widget build(BuildContext context) {
    final color = _color(context);
    final maxHeight = MediaQuery.sizeOf(context).height * .8;
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () {
          Navigator.of(context).pop(false);
        },
      },
      child: Dialog(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: 0,
            maxWidth: 560,
            maxHeight: maxHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: SingleChildScrollView(
              child: FocusTraversalGroup(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(_icon, size: 44, color: color),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        if (secondaryLabel != null)
                          TextButton(
                            autofocus: autofocusSecondary,
                            onPressed: () => Navigator.of(context).pop(false),
                            child: Text(secondaryLabel!),
                          ),
                        FilledButton(
                          autofocus: !autofocusSecondary,
                          onPressed: () {
                            Navigator.of(context).pop(true);
                            onPrimary?.call();
                          },
                          child: Text(primaryLabel),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
