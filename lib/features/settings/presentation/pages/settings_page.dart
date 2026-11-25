import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/theme/app_colors.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _username = TextEditingController();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _showCurrent = false, _showPassword = false, _showConfirmation = false;
  bool _savingProfile = false, _changingPassword = false;
  String? _profileMessage, _passwordMessage;
  bool? _profileSuccess, _passwordSuccess;
  String? _loadedId;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _email,
      _username,
      _current,
      _password,
      _confirmation,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final user = auth.user;
    if (user == null) return const Center(child: CircularProgressIndicator());
    if (_loadedId != '${user.idPengguna}') {
      _loadedId = '${user.idPengguna}';
      _name.text = user.namaLengkap;
      _email.text = user.email ?? '';
      _username.text = user.username;
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final profile = _Panel(
                title: 'Edit Profil',
                child: _profileForm(user.roleName),
              );
              final password = _Panel(
                title: 'Ganti Password',
                child: _passwordForm(),
              );
              return wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: profile),
                        const SizedBox(width: 20),
                        Expanded(child: password),
                      ],
                    )
                  : Column(
                      children: [profile, const SizedBox(height: 20), password],
                    );
            },
          ),
        ],
      ),
    );
  }

  Widget _profileForm(String role) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _name,
        decoration: const InputDecoration(labelText: 'Nama Lengkap'),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _email,
        decoration: const InputDecoration(labelText: 'Email'),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _username,
        decoration: const InputDecoration(labelText: 'Username'),
      ),
      const SizedBox(height: 14),
      InputDecorator(
        decoration: const InputDecoration(labelText: 'Role'),
        child: Text(role),
      ),
      const SizedBox(height: 18),
      if (_profileMessage != null)
        _Feedback(message: _profileMessage!, success: _profileSuccess == true),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(onPressed: _resetProfile, child: const Text('Reset')),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _savingProfile ? null : _saveProfile,
            child: Text(_savingProfile ? 'Menyimpan...' : 'Simpan Perubahan'),
          ),
        ],
      ),
    ],
  );

  Widget _passwordForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _passwordField(
        _current,
        'Password Lama',
        _showCurrent,
        () => setState(() => _showCurrent = !_showCurrent),
      ),
      const SizedBox(height: 14),
      _passwordField(
        _password,
        'Password Baru',
        _showPassword,
        () => setState(() => _showPassword = !_showPassword),
      ),
      const SizedBox(height: 8),
      Text(
        _password.text.length >= 8
            ? 'Password memenuhi minimal 8 karakter.'
            : 'Minimal 8 karakter.',
        style: TextStyle(
          color: _password.text.length >= 8
              ? AppColors.success
              : AppColors.textSecondary,
        ),
      ),
      const SizedBox(height: 14),
      _passwordField(
        _confirmation,
        'Konfirmasi Password Baru',
        _showConfirmation,
        () => setState(() => _showConfirmation = !_showConfirmation),
      ),
      const SizedBox(height: 18),
      if (_passwordMessage != null)
        _Feedback(
          message: _passwordMessage!,
          success: _passwordSuccess == true,
        ),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(onPressed: _resetPassword, child: const Text('Reset')),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _changingPassword ? null : _changePassword,
            child: Text(_changingPassword ? 'Memproses...' : 'Ganti Password'),
          ),
        ],
      ),
    ],
  );

  Widget _passwordField(
    TextEditingController controller,
    String label,
    bool visible,
    VoidCallback toggle,
  ) => TextField(
    controller: controller,
    obscureText: !visible,
    onChanged: (_) => setState(() {}),
    decoration: InputDecoration(
      labelText: label,
      suffixIcon: IconButton(
        onPressed: toggle,
        icon: Icon(
          visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        ),
      ),
    ),
  );

  Future<void> _saveProfile() async {
    if (_name.text.trim().isEmpty || _username.text.trim().isEmpty) {
      setState(() {
        _profileSuccess = false;
        _profileMessage = 'Nama lengkap dan username wajib diisi.';
      });
      return;
    }
    setState(() {
      _savingProfile = true;
      _profileMessage = null;
    });
    final result = await ref
        .read(authControllerProvider.notifier)
        .updateOwnProfile(
          name: _name.text.trim(),
          username: _username.text.trim(),
          email: _email.text.trim().isEmpty ? null : _email.text.trim(),
        );
    if (!mounted) return;
    setState(() {
      _savingProfile = false;
      _profileSuccess = result is! AppException;
      _profileMessage = result is AppException
          ? result.message
          : 'Profil berhasil diperbarui.';
    });
  }

  Future<void> _changePassword() async {
    if (_password.text.length < 8) {
      setState(() {
        _passwordSuccess = false;
        _passwordMessage = 'Password baru minimal 8 karakter.';
      });
      return;
    }
    if (_password.text != _confirmation.text) {
      setState(() {
        _passwordSuccess = false;
        _passwordMessage = 'Konfirmasi password tidak sama.';
      });
      return;
    }
    setState(() {
      _changingPassword = true;
      _passwordMessage = null;
    });
    final error = await ref
        .read(authControllerProvider.notifier)
        .changeOwnPassword(
          currentPassword: _current.text,
          password: _password.text,
        );
    if (!mounted) return;
    if (error == null) {
      setState(() {
        _changingPassword = false;
        _passwordSuccess = true;
        _passwordMessage = 'Password berhasil diubah. Silakan login kembali.';
      });
    } else {
      setState(() {
        _changingPassword = false;
        _passwordSuccess = false;
        _passwordMessage = error is AppException
            ? error.message
            : 'Password gagal diubah.';
      });
    }
  }

  void _resetProfile() {
    final user = ref.read(authControllerProvider).user;
    if (user != null) {
      _name.text = user.namaLengkap;
      _email.text = user.email ?? '';
      _username.text = user.username;
    }
    setState(() => _profileMessage = null);
  }

  void _resetPassword() {
    _current.clear();
    _password.clear();
    _confirmation.clear();
    setState(() => _passwordMessage = null);
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 20),
        child,
      ],
    ),
  );
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.message, required this.success});
  final String message;
  final bool success;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      message,
      style: TextStyle(color: success ? AppColors.success : AppColors.error),
    ),
  );
}
