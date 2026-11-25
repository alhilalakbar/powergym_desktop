import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:powergym_desktop/core/exceptions/app_exception.dart';
import 'package:powergym_desktop/core/navigation/app_navigation.dart';
import 'package:powergym_desktop/features/authentication/domain/auth_user.dart';
import 'package:powergym_desktop/features/authentication/presentation/providers/auth_providers.dart';
import 'package:powergym_desktop/shared/widgets/app_data_table.dart';
import 'package:powergym_desktop/shared/widgets/transaction_toolbar.dart';
import 'package:powergym_desktop/shared/widgets/feedback_dialog.dart';
import 'package:powergym_desktop/shared/models/pagination.dart';
import 'package:powergym_desktop/features/user_management/data/models/user_management_models.dart';
import 'package:powergym_desktop/features/user_management/data/repositories/user_management_repository.dart';
import 'package:powergym_desktop/features/user_management/presentation/providers/user_management_providers.dart';

class UserManagementPage extends ConsumerStatefulWidget {
  const UserManagementPage({super.key});

  @override
  ConsumerState<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends ConsumerState<UserManagementPage> {
  int page = 1;
  bool loading = true;
  Object? error;
  PageResult<UserModel>? result;
  String search = '';
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final value = await ref
          .read(userManagementRepositoryProvider)
          .users(page: page, search: search);

      if (!mounted) return;

      setState(() {
        result = value;
        loading = false;
      });
    } catch (value) {
      if (!mounted) return;

      setState(() {
        error = value;
        loading = false;
      });
    }
  }

  Future<void> _form([UserModel? user]) async {
    final actor = ref.read(authControllerProvider).user;
    if (actor == null) return;

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => UserFormDialog(
        repository: ref.read(userManagementRepositoryProvider),
        actor: actor,
        user: user,
      ),
    );

    if (saved == true && mounted) {
      await _load();

      if (mounted) {
        await AppFeedback.showSuccess(
          context,
          title: 'Pengguna Tersimpan',
          message: 'Pengguna berhasil disimpan.',
        );
      }
    }
  }

  void _detail(UserModel user) => showDialog<void>(
    context: context,
    builder: (_) => UserDetailDialog(user: user),
  );

  Future<void> _resetPassword(UserModel user) async {
    final confirmed = await AppFeedback.confirm(
      context,
      title: 'Reset password pengguna?',
      message:
          'Password sementara akan dibuat dan hanya ditampilkan sekali. '
          'Pengguna wajib menggantinya saat masuk berikutnya.',
      confirmLabel: 'Reset password',
    );

    if (!confirmed || !mounted) return;

    try {
      final result = await ref
          .read(userManagementRepositoryProvider)
          .resetPassword(user.id);

      if (!mounted) return;

      await AppFeedback.showInformation(
        context,
        title: 'Password sementara berhasil dibuat',
        message:
            'Sampaikan password sementara berikut kepada pengguna secara aman:\n\n'
            '${result.temporaryPassword}\n\n'
            'Password ini tidak akan ditampilkan lagi.',
      );

      await _load();
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('========== RESET PASSWORD ERROR ==========');
        debugPrint('Runtime Type : ${error.runtimeType}');

        if (error is AppException) {
          debugPrint('Message      : ${error.message}');
          debugPrint('Status Code  : ${error.statusCode}');
          debugPrint('Method       : ${error.method}');
          debugPrint('Endpoint     : ${error.endpoint}');
          debugPrint('Dio Type     : ${error.dioType}');
          debugPrint('Error Code   : ${error.errorCode}');
          debugPrint('Root Error   : ${error.rootException}');
        } else {
          debugPrint('Original Error: $error');
        }

        debugPrint('Stack Trace:');
        debugPrintStack(stackTrace: stackTrace);
        debugPrint('===========================================');
      }

      if (mounted) {
        await AppFeedback.showException(
          context,
          title: 'Gagal Mereset Password',
          error: error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TransactionToolbar(
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: loading ? null : _load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          center: FilledButton.icon(
            onPressed: loading ? null : () => _form(),
            icon: const Icon(Icons.add),
            label: const Text('Tambah Pengguna'),
          ),
          search: TextField(
            decoration: const InputDecoration(
              labelText: 'Cari nama, username, atau email',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
            onChanged: _onSearchChanged,
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : error != null
              ? _ErrorState(error: error!, onRetry: _load)
              : _content(),
        ),
      ],
    ),
  );

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();

    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;

      setState(() {
        search = value;
        page = 1;
      });

      _load();
    });
  }

  Widget _content() {
    final value = result;

    if (value == null || value.items.isEmpty) {
      return Center(
        child: Text(
          search.trim().isEmpty
              ? 'Belum ada pengguna.'
              : 'Pengguna tidak ditemukan.',
        ),
      );
    }

    final actor = ref.watch(authControllerProvider).user;
    final isOwner = actor?.navigationRole == NavigationRole.owner;

    return Column(
      children: [
        Expanded(
          child: AppDataTable<UserModel>(
            items: value.items,
            columns: [
              AppTableColumn(
                label: 'No.',
                width: 48,
                numeric: true,
                cell: (_, index) => Text(
                  '${(value.meta.currentPage - 1) * value.meta.perPage + index + 1}',
                ),
              ),
              AppTableColumn(
                label: 'Nama Lengkap',
                width: 230,
                cell: (item, _) => Text(
                  item.fullName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              AppTableColumn(
                label: 'Username',
                width: 170,
                cell: (item, _) => Text(item.username),
              ),
              AppTableColumn(
                label: 'Email',
                width: 240,
                cell: (item, _) => Text(item.email ?? '-'),
              ),
              AppTableColumn(
                label: 'Role',
                width: 110,
                cell: (item, _) => Text(item.role.name),
              ),
              AppTableColumn(
                label: 'Aksi',
                width: 145,
                cell: (item, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Detail',
                      icon: const Icon(Icons.visibility_outlined, size: 19),
                      onPressed: () => _detail(item),
                    ),
                    if (isOwner ||
                        item.id == actor?.idPengguna ||
                        item.role.name != 'Owner')
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(Icons.edit_outlined, size: 19),
                        onPressed: () => _form(item),
                      ),
                    if (isOwner &&
                        (item.role.name == 'Admin' ||
                            item.role.name == 'Kasir'))
                      IconButton(
                        tooltip: 'Reset password',
                        icon: const Icon(Icons.key_outlined, size: 19),
                        onPressed: () => _resetPassword(item),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        AppTablePagination(
          meta: value.meta,
          onPrevious: value.meta.currentPage > 1
              ? () {
                  page--;
                  _load();
                }
              : null,
          onNext: value.meta.currentPage < value.meta.lastPage
              ? () {
                  page++;
                  _load();
                }
              : null,
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is ForbiddenException
        ? 'Anda tidak memiliki akses ke manajemen pengguna.'
        : error is UnauthorizedException
        ? 'Anda tidak memiliki akses ke manajemen pengguna.'
        : 'Pengguna tidak dapat dimuat.';

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

class UserDetailDialog extends StatelessWidget {
  const UserDetailDialog({required this.user, super.key});

  final UserModel user;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Detail Pengguna'),
    content: SizedBox(
      width: 460,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DetailLine(label: 'Nama Lengkap', value: user.fullName),
          _DetailLine(label: 'Username', value: user.username),
          _DetailLine(label: 'Email', value: user.email ?? '-'),
          _DetailLine(label: 'Role', value: user.role.name),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 130, child: Text(label)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class UserFormDialog extends StatefulWidget {
  const UserFormDialog({
    required this.repository,
    required this.actor,
    this.user,
    super.key,
  });

  final UserManagementRepository repository;
  final AuthUser actor;
  final UserModel? user;

  @override
  State<UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<UserFormDialog> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController fullName;
  late final TextEditingController username;
  late final TextEditingController email;
  late final TextEditingController password;
  late final TextEditingController confirmation;

  late int? roleId;
  bool saving = false;

  bool get editing => widget.user != null;
  bool get self => editing && widget.user!.id == widget.actor.idPengguna;
  bool get owner => widget.actor.navigationRole == NavigationRole.owner;
  bool get canChooseRole => owner && !self;
  bool get canChangePassword => !editing || self;

  List<UserRoleModel> get availableRoles {
    if (owner) return userRoles;
    return userRoles.where((role) => role.name != 'Owner').toList();
  }

  @override
  void initState() {
    super.initState();

    final user = widget.user;

    fullName = TextEditingController(text: user?.fullName ?? '');
    username = TextEditingController(text: user?.username ?? '');
    email = TextEditingController(text: user?.email ?? '');
    password = TextEditingController();
    confirmation = TextEditingController();

    roleId =
        user?.roleId ??
        (availableRoles.isNotEmpty ? availableRoles.first.id : null);
  }

  @override
  void dispose() {
    fullName.dispose();
    username.dispose();
    email.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  String? requiredValue(String? value) =>
      value == null || value.trim().isEmpty ? 'Wajib diisi' : null;

  String? passwordValue(String? value) {
    if (!editing && (value == null || value.isEmpty)) {
      return 'Wajib diisi';
    }

    if (value != null && value.isNotEmpty && value.length < 8) {
      return 'Minimal 8 karakter';
    }

    return null;
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate() || roleId == null) return;

    setState(() => saving = true);

    try {
      final payload = <String, dynamic>{
        'nama_lengkap': fullName.text.trim(),
        'username': username.text.trim(),
        'email': email.text.trim().isEmpty ? null : email.text.trim(),
      };

      if (!editing || canChooseRole) {
        payload['id_role'] = roleId;
      }

      if (password.text.isNotEmpty) {
        payload['password'] = password.text;
      }

      if (editing) {
        await widget.repository.updateUser(widget.user!.id, payload);
      } else {
        payload['password'] = password.text;
        await widget.repository.createUser(payload);
      }

      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      final details = error is ValidationException
          ? formatValidationErrors(error.errors)
          : '';

      final message = details.isEmpty
          ? 'Pengguna gagal disimpan: ${describeException(error)}'
          : 'Pengguna gagal disimpan: ${describeException(error)}\n$details';

      await AppFeedback.showError(
        context,
        title: 'Gagal Menyimpan Pengguna',
        message: message,
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(editing ? 'Edit Pengguna' : 'Tambah Pengguna'),
    content: SizedBox(
      width: 500,
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: fullName,
                decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                validator: requiredValue,
              ),
              TextFormField(
                controller: username,
                maxLength: 50,
                decoration: const InputDecoration(labelText: 'Username'),
                validator: requiredValue,
              ),
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email (opsional)',
                ),
              ),
              if (!editing || canChooseRole)
                DropdownButtonFormField<int>(
                  initialValue: roleId,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: [
                    for (final role in availableRoles)
                      DropdownMenuItem(value: role.id, child: Text(role.name)),
                  ],
                  onChanged: saving
                      ? null
                      : (value) => setState(() => roleId = value),
                  validator: (value) => value == null ? 'Pilih role' : null,
                ),
              if (canChangePassword) ...[
                TextFormField(
                  controller: password,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: editing
                        ? 'Password baru (opsional)'
                        : 'Password',
                  ),
                  validator: passwordValue,
                ),
                TextFormField(
                  controller: confirmation,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Konfirmasi Password',
                  ),
                  validator: (value) {
                    if (password.text.isEmpty && editing) return null;

                    return value != password.text
                        ? 'Password tidak sama'
                        : null;
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: saving ? null : submit,
        child: saving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(),
              )
            : const Text('Simpan'),
      ),
    ],
  );
}
