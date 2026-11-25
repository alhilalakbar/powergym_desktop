import 'package:flutter/material.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';

class ReportLoadingView extends StatelessWidget {
  const ReportLoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class ReportErrorView extends StatelessWidget {
  const ReportErrorView({
    required this.onRetry,
    this.error,
    this.showDetails = false,
    super.key,
  });

  final Object? error;
  final VoidCallback onRetry;
  final bool showDetails;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          showDetails && error != null
              ? 'Gagal memuat laporan: ${describeException(error!)}'
              : 'Gagal memuat laporan.',
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
      ],
    ),
  );
}
