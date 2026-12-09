import 'package:material_ui/material_ui.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/setup_service.dart';

class AuthScreen extends StatefulWidget {
  final InstallMode installMode;
  final String? defaultCoreId;
  final LocalAuthService authService;
  final ValueChanged<ActiveSession> onAuthenticated;
  final VoidCallback? onOpenSetup;

  const AuthScreen({
    super.key,
    required this.installMode,
    required this.authService,
    required this.onAuthenticated,
    this.defaultCoreId,
    this.onOpenSetup,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegisterMode = false;
  bool _isSubmitting = false;
  String? _errorText;
  List<UserAccount> _existingUsers = const [];

  late final TextEditingController _coreIdController;
  late final TextEditingController _usernameController;
  late final TextEditingController _displayNameController;
  late final TextEditingController _passwordController;
  late final TextEditingController _confirmPasswordController;
  late UserRole _registerRole;

  @override
  void initState() {
    super.initState();
    _coreIdController = TextEditingController(text: widget.defaultCoreId ?? 'CORE-SITE-01');

    _registerRole = switch (widget.installMode) {
      InstallMode.core || InstallMode.coreAndClient => UserRole.admin,
      InstallMode.client => UserRole.operator,
      InstallMode.tools => UserRole.user,
    };

    final defaultLogin = switch (widget.installMode) {
      InstallMode.core || InstallMode.coreAndClient => 'admin',
      InstallMode.client => 'operator',
      InstallMode.tools => '',
    };

    _usernameController = TextEditingController(text: defaultLogin);
    _displayNameController = TextEditingController();
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _loadExistingUsers();
  }

  Future<void> _loadExistingUsers() async {
    final users = await widget.authService.loadUsers();
    if (!mounted) return;
    setState(() {
      _existingUsers = users;
      // Если пользователей ещё нет, удобно сразу показать вкладку регистрации
      if (users.isEmpty && widget.installMode != InstallMode.tools) {
        _isRegisterMode = true;
      }
    });
  }

  @override
  void dispose() {
    _coreIdController.dispose();
    _usernameController.dispose();
    _displayNameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _errorText = null;
      _isSubmitting = true;
    });

    try {
      final login = _usernameController.text.trim();
      final pass = _passwordController.text;
      final coreId = _coreIdController.text.trim().isEmpty
          ? null
          : _coreIdController.text.trim();

      if (_isRegisterMode) {
        if (pass != _confirmPasswordController.text) {
          throw ArgumentError('Пароли не совпадают');
        }
        final created = await widget.authService.registerUser(
          username: login,
          displayName: _displayNameController.text.trim(),
          password: pass,
          role: _registerRole,
        );
        final session = await widget.authService.createSession(
          user: created,
          installMode: widget.installMode,
          coreId: coreId,
        );
        if (!mounted) return;
        widget.onAuthenticated(session);
        return;
      }

      UserRole? expectedRole;
      if (widget.installMode == InstallMode.client) {
        expectedRole = UserRole.operator;
      } else if (widget.installMode == InstallMode.tools) {
        expectedRole = UserRole.user;
      }

      final user = await widget.authService.authenticate(
        username: login,
        password: pass,
        expectedRole: expectedRole,
      );

      if (user == null) {
        throw StateError(
          expectedRole != null
              ? 'Неверный логин, пароль или учётная запись не относится к группе ${expectedRole.shortLabel}'
              : 'Неверный логин или пароль',
        );
      }

      final session = await widget.authService.createSession(
        user: user,
        installMode: widget.installMode,
        coreId: coreId,
      );
      if (!mounted) return;
      widget.onAuthenticated(session);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceFirst('Bad state: ', '').replaceFirst('Invalid argument (not there): ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final modeTitle = switch (widget.installMode) {
      InstallMode.core => 'Ядро',
      InstallMode.coreAndClient => 'Ядро + Клиент',
      InstallMode.client => 'Клиент',
      InstallMode.tools => 'Инструменты',
    };

    final infoBanner = switch (widget.installMode) {
      InstallMode.core || InstallMode.coreAndClient =>
        'Вход в узел «$modeTitle». Администратор (admin) имеет полные права на проекты, оборудование и пользователей.',
      InstallMode.client =>
        'Вход в Клиентскую часть по идентификатору Ядра под учётной записью operator, созданной администратором.',
      InstallMode.tools =>
        'Режим «Инструменты»: авторизация под user (инженер/монтажник/техник) даёт доступ к списку оборудования и общим данным объекта без возможности редактирования.',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text('Авторизация — $modeTitle'),
        actions: [
          if (widget.onOpenSetup != null)
            TextButton.icon(
              onPressed: widget.onOpenSetup,
              icon: const Icon(Icons.settings_suggest_outlined),
              label: const Text('Установщик'),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _isRegisterMode ? 'Регистрация учётной записи' : 'Вход в систему',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest
                            .withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(infoBanner),
                    ),
                    const SizedBox(height: 14),
                    if (widget.installMode != InstallMode.tools)
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment<bool>(
                            value: false,
                            label: Text('Вход'),
                          ),
                          ButtonSegment<bool>(
                            value: true,
                            label: Text('Регистрация'),
                          ),
                        ],
                        selected: {_isRegisterMode},
                        onSelectionChanged: (set) {
                          setState(() {
                            _isRegisterMode = set.first;
                            _errorText = null;
                          });
                        },
                      ),
                    const SizedBox(height: 16),
                    if (widget.installMode == InstallMode.client ||
                        widget.installMode == InstallMode.tools) ...[
                      TextField(
                        controller: _coreIdController,
                        decoration: InputDecoration(
                          labelText: widget.installMode == InstallMode.client
                              ? 'Идентификатор Ядра *'
                              : 'Идентификатор Ядра / объекта',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: _usernameController,
                      decoration: const InputDecoration(
                        labelText: 'Логин *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (_isRegisterMode) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _displayNameController,
                        decoration: const InputDecoration(
                          labelText: 'Имя / должность (например, Инженер монтажа)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<UserRole>(
                        initialValue: _registerRole,
                        decoration: const InputDecoration(
                          labelText: 'Группа пользователя',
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
                        onChanged: (val) {
                          if (val != null) setState(() => _registerRole = val);
                        },
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Пароль *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (_isRegisterMode) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _confirmPasswordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Повторите пароль *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    if (_errorText != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorText!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: Text(
                        _isSubmitting
                            ? 'Подождите...'
                            : (_isRegisterMode ? 'Зарегистрировать и войти' : 'Войти'),
                      ),
                    ),
                    if (_existingUsers.isNotEmpty) ...[
                      const Divider(height: 24),
                      Text(
                        'Локальные учётные записи на узле: ${_existingUsers.map((u) => '${u.username} (${u.role.shortLabel})').join(', ')}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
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