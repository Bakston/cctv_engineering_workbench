import 'package:material_ui/material_ui.dart';
import '../../core/services/auth_service.dart';

class UsersManagementDialog extends StatefulWidget {
  final LocalAuthService authService;

  const UsersManagementDialog({
    super.key,
    required this.authService,
  });

  @override
  State<UsersManagementDialog> createState() => _UsersManagementDialogState();
}

class _UsersManagementDialogState extends State<UsersManagementDialog> {
  final _usernameController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _passwordController = TextEditingController();

  UserRole _selectedRole = UserRole.operator;
  List<UserAccount> _users = const [];
  bool _loading = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    _reloadUsers();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _displayNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _reloadUsers() async {
    final list = await widget.authService.loadUsers();
    if (!mounted) return;
    setState(() {
      _users = list;
      _loading = false;
    });
  }

  Future<void> _addUser() async {
    setState(() => _message = null);
    try {
      await widget.authService.registerUser(
        username: _usernameController.text,
        displayName: _displayNameController.text,
        password: _passwordController.text,
        role: _selectedRole,
      );
      _usernameController.clear();
      _displayNameController.clear();
      _passwordController.clear();
      await _reloadUsers();
      if (!mounted) return;
      setState(() => _message = 'Пользователь добавлен');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _message = e
            .toString()
            .replaceFirst('Bad state: ', '')
            .replaceFirst('Invalid argument (not there): ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Управление пользователями (admin)'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'Логин (например, operator_1 или tech_ivan)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _displayNameController,
                decoration: const InputDecoration(
                  labelText: 'Имя / должность',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<UserRole>(
                initialValue: _selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Группа прав',
                  border: OutlineInputBorder(),
                ),
                items: UserRole.values
                    .map(
                      (r) => DropdownMenuItem<UserRole>(
                        value: r,
                        child: Text(r.title),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedRole = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Пароль (не менее 4 символов)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _addUser,
                icon: const Icon(Icons.person_add),
                label: const Text('Создать пользователя'),
              ),
              if (_message != null) ...[
                const SizedBox(height: 8),
                Text(_message!),
              ],
              const Divider(height: 24),
              const Text(
                'Зарегистрированные пользователи:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_users.isEmpty)
                const Text('Пользователей пока нет')
              else
                ..._users.map(
                  (u) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.badge_outlined),
                    title: Text('${u.username} — ${u.displayName}'),
                    subtitle: Text(u.role.title),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Закрыть'),
        ),
      ],
    );
  }
}