import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';

class MandatoryPasswordChangePage extends ConsumerStatefulWidget {
  const MandatoryPasswordChangePage({super.key});

  @override
  ConsumerState<MandatoryPasswordChangePage> createState() =>
      _MandatoryPasswordChangePageState();
}

class _MandatoryPasswordChangePageState
    extends ConsumerState<MandatoryPasswordChangePage> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _showPassword = false;
  bool _showConfirmation = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.background),
          const ModalBarrier(dismissible: false, color: Colors.transparent),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Dialog(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: _form(context),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _form(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Wajib Ganti Password',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 8),
      const Text('Buat password baru sebelum melanjutkan ke aplikasi.'),
      const SizedBox(height: 24),
      _passwordField(
        controller: _password,
        label: 'Password Baru',
        visible: _showPassword,
        toggle: () => setState(() => _showPassword = !_showPassword),
      ),
      const SizedBox(height: 14),
      _passwordField(
        controller: _confirmation,
        label: 'Konfirmasi Password Baru',
        visible: _showConfirmation,
        toggle: () => setState(() => _showConfirmation = !_showConfirmation),
      ),
      const SizedBox(height: 8),
      Text('Minimal 8 karakter.', style: Theme.of(context).textTheme.bodySmall),
      if (_error != null) ...[
        const SizedBox(height: 16),
        Text(_error!, style: const TextStyle(color: AppColors.error)),
      ],
      const SizedBox(height: 24),
      FilledButton(
        onPressed: _saving ? null : _submit,
        child: Text(_saving ? 'Memproses...' : 'Ganti Password'),
      ),
    ],
  );

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required bool visible,
    required VoidCallback toggle,
  }) => TextField(
    controller: controller,
    obscureText: !visible,
    enabled: !_saving,
    decoration: InputDecoration(
      labelText: label,
      suffixIcon: IconButton(
        onPressed: _saving ? null : toggle,
        icon: Icon(
          visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        ),
      ),
    ),
  );

  Future<void> _submit() async {
    final password = _password.text;
    if (password.length < 8) {
      setState(() => _error = 'Password baru minimal 8 karakter.');
      return;
    }
    if (password != _confirmation.text) {
      setState(() => _error = 'Konfirmasi password tidak sama.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await ref
        .read(authControllerProvider.notifier)
        .changeOwnPassword(password: password);
    if (!mounted) return;
    if (result != null) {
      setState(() {
        _saving = false;
        _error = result is AppException
            ? result.userMessage
            : 'Password gagal diubah.';
      });
    }
  }
}
