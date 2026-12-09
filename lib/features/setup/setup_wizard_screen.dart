import 'package:material_ui/material_ui.dart';
import '../../core/services/setup_service.dart';

class SetupWizardScreen extends StatefulWidget {
  final String baseDataDir;
  final LocalProfileConfig? currentConfig;
  final SetupEmulator emulator;
  final Future<void> Function(LocalProfileConfig newConfig) onCompleted;

  const SetupWizardScreen({
    super.key,
    required this.baseDataDir,
    required this.emulator,
    required this.onCompleted,
    this.currentConfig,
  });

  @override
  State<SetupWizardScreen> createState() => _SetupWizardScreenState();
}

class _SetupWizardScreenState extends State<SetupWizardScreen> {
  late InstallMode _selectedMode;
  int _stepIndex = 0;

  // Общие поля
  late final TextEditingController _nodeNameController;

  // Поля Ядра и SQL Server
  bool _isCheckingSql = false;
  bool _isInstallingSql = false;
  bool _sqlInstalled = false;
  String _sqlStatusText = 'Наличие SQL Server не проверено';

  bool _isTestingConnection = false;
  bool? _connectionOk;
  String _connectionStatusText = 'Подключение к БД не проверялось';

  bool _useWindowsAuth = true;
  late final TextEditingController _sqlHostController;
  late final TextEditingController _sqlPortController;
  late final TextEditingController _sqlDbController;
  late final TextEditingController _sqlUserController;
  late final TextEditingController _sqlPasswordController;
  late final TextEditingController _coreIdController;

  // Поля Клиента (admin при Core+Client, operator при Client)
  late final TextEditingController _adminPasswordController;
  late final TextEditingController _adminPasswordConfirmController;
  late final TextEditingController _clientCoreIdController;
  late final TextEditingController _operatorLoginController;
  late final TextEditingController _operatorPasswordController;
  String? _validationError;

  // Прогресс установки
  bool _isInstalling = false;
  double _progress = 0.0;
  String _installMessage = 'Готово к установке';

  @override
  void initState() {
    super.initState();
    final cfg = widget.currentConfig;
    final sql = cfg?.coreConfig?.sql;

    _selectedMode = cfg?.installMode ?? InstallMode.core;
    _nodeNameController = TextEditingController(text: cfg?.nodeName ?? 'NODE-01');

    _sqlInstalled = sql?.isSqlInstalled ?? false;
    _sqlStatusText = _sqlInstalled
        ? 'SQL Server обнаружен'
        : 'Нажмите «Проверить SQL Server»';
    _useWindowsAuth = sql?.useWindowsAuth ?? true;

    _sqlHostController = TextEditingController(text: sql?.host ?? 'localhost');
    _sqlPortController = TextEditingController(text: '${sql?.port ?? 1433}');
    _sqlDbController = TextEditingController(
      text: sql?.databaseName ?? 'cctv_workbench_core',
    );
    _sqlUserController = TextEditingController(text: sql?.username ?? 'sa');
    _sqlPasswordController = TextEditingController(text: sql?.password ?? '');
    _coreIdController = TextEditingController(
      text: cfg?.coreConfig?.coreId ?? 'CORE-SITE-01',
    );

    _adminPasswordController = TextEditingController();
    _adminPasswordConfirmController = TextEditingController();
    _clientCoreIdController = TextEditingController(
      text: cfg?.clientConfig?.coreId ?? 'CORE-SITE-01',
    );
    _operatorLoginController = TextEditingController(
      text: cfg?.clientConfig?.loginUsername ?? 'operator',
    );
    _operatorPasswordController = TextEditingController();

    _checkSqlOnStart();
  }

  Future<void> _checkSqlOnStart() async {
    setState(() {
      _isCheckingSql = true;
      _sqlStatusText = 'Проверка наличия SQL Server на ПК...';
    });
    final found = await widget.emulator.checkSqlServerInstalled();
    if (!mounted) return;
    setState(() {
      _isCheckingSql = false;
      _sqlInstalled = found;
      _sqlStatusText = found
          ? 'SQL Server найден на ПК'
          : 'SQL Server не найден — можно установить';
    });
  }

  Future<void> _installSqlServer() async {
    setState(() {
      _isInstallingSql = true;
      _sqlStatusText = 'Установка SQL Server...';
    });

    await widget.emulator.installSqlServer(
      onProgress: (step, _) {
        if (!mounted) return;
        setState(() => _sqlStatusText = step);
      },
    );

    if (!mounted) return;
    setState(() {
      _isInstallingSql = false;
      _sqlInstalled = true;
      _sqlStatusText = 'SQL Server установлен';
    });
  }

  SqlServerConfig _buildSqlConfig() {
    return SqlServerConfig(
      isSqlInstalled: _sqlInstalled,
      host: _sqlHostController.text.trim().isEmpty
          ? 'localhost'
          : _sqlHostController.text.trim(),
      port: int.tryParse(_sqlPortController.text.trim()) ?? 1433,
      databaseName: _sqlDbController.text.trim().isEmpty
          ? 'cctv_workbench_core'
          : _sqlDbController.text.trim(),
      username: _sqlUserController.text.trim(),
      password: _sqlPasswordController.text,
      useWindowsAuth: _useWindowsAuth,
    );
  }

  Future<void> _testConnection() async {
    setState(() {
      _isTestingConnection = true;
      _connectionOk = null;
      _connectionStatusText = 'Проверка подключения к БД...';
    });

    final ok = await widget.emulator.testSqlConnection(_buildSqlConfig());
    if (!mounted) return;
    setState(() {
      _isTestingConnection = false;
      _connectionOk = ok;
      _connectionStatusText = ok
          ? 'Подключение к БД SQL Server успешно'
          : 'Ошибка подключения: проверьте параметры БД';
    });
  }

  List<String> _stepTitlesForMode(InstallMode mode) {
    return switch (mode) {
      InstallMode.core => [
          '1. Режим',
          '2. Настройки Ядра',
          '3. Установка',
        ],
      InstallMode.coreAndClient => [
          '1. Режим',
          '2. Настройки Ядра',
          '3. Администратор клиента',
          '4. Установка',
        ],
      InstallMode.client => [
          '1. Режим',
          '2. Подключение к Ядру',
          '3. Установка',
        ],
      InstallMode.tools => [
          '1. Режим',
          '2. Установка',
        ],
    };
  }

  bool _isInstallStep(InstallMode mode, int step) {
    final total = _stepTitlesForMode(mode).length;
    return step == total - 1;
  }

  Future<void> _onNextPressed() async {
    setState(() => _validationError = null);

    // Шаг 0: выбор режима
    if (_stepIndex == 0) {
      if (_selectedMode == InstallMode.tools) {
        // Для Инструментов настроек при установке нет — сразу к установке
        setState(() => _stepIndex = 1);
        await _runInstallation();
        return;
      }
      setState(() => _stepIndex = 1);
      return;
    }

    // Ветка Ядро / Ядро + Клиент: Шаг 1 — настройки Ядра
    if (_selectedMode == InstallMode.core ||
        _selectedMode == InstallMode.coreAndClient) {
      if (_stepIndex == 1) {
        if (!_sqlInstalled) {
          setState(() {
            _validationError =
                'Сначала проверьте или установите SQL Server на ПК';
          });
          return;
        }
        if (_coreIdController.text.trim().isEmpty) {
          setState(() {
            _validationError = 'Укажите идентификатор Ядра';
          });
          return;
        }
        if (_connectionOk != true) {
          await _testConnection();
          if (_connectionOk != true) {
            setState(() {
              _validationError = 'Проверьте корректность подключения к БД';
            });
            return;
          }
        }

        if (_selectedMode == InstallMode.core) {
          setState(() => _stepIndex = 2);
          await _runInstallation();
        } else {
          setState(() => _stepIndex = 2); // Переход к настройке Клиента (admin)
        }
        return;
      }

      // Ветка Ядро + Клиент: Шаг 2 — пароль для admin
      if (_selectedMode == InstallMode.coreAndClient && _stepIndex == 2) {
        final pass = _adminPasswordController.text;
        final confirm = _adminPasswordConfirmController.text;
        if (pass.length < 4) {
          setState(() {
            _validationError = 'Придумайте пароль для admin (не менее 4 символов)';
          });
          return;
        }
        if (pass != confirm) {
          setState(() {
            _validationError = 'Пароли не совпадают';
          });
          return;
        }

        setState(() => _stepIndex = 3);
        await _runInstallation();
        return;
      }
    }

    // Ветка Клиент: Шаг 1 — идентификатор Ядра + логин и пароль operator
    if (_selectedMode == InstallMode.client && _stepIndex == 1) {
      final coreId = _clientCoreIdController.text.trim();
      final login = _operatorLoginController.text.trim();
      final password = _operatorPasswordController.text;

      if (coreId.isEmpty) {
        setState(() => _validationError = 'Введите идентификатор Ядра');
        return;
      }
      if (login.isEmpty || password.isEmpty) {
        setState(() {
          _validationError = 'Введите логин и пароль пользователя operator';
        });
        return;
      }

      final valid = await widget.emulator.verifyClientOperator(
        coreId: coreId,
        operatorLogin: login,
        operatorPassword: password,
      );
      if (!mounted) return;
      if (!valid) {
        setState(() {
          _validationError = 'Не удалось подтвердить параметры подключения operator';
        });
        return;
      }

      setState(() => _stepIndex = 2);
      await _runInstallation();
    }
  }

  Future<void> _runInstallation() async {
    setState(() {
      _isInstalling = true;
      _progress = 0.05;
      _installMessage = 'Запуск установки...';
    });

    final coreConfig = (_selectedMode == InstallMode.core ||
            _selectedMode == InstallMode.coreAndClient)
        ? CoreConfig(
            coreId: _coreIdController.text.trim(),
            sql: _buildSqlConfig(),
          )
        : null;

    final clientConfig = switch (_selectedMode) {
      InstallMode.coreAndClient => ClientNodeConfig(
          coreId: _coreIdController.text.trim(),
          loginUsername: 'admin',
          adminPasswordSetAt: DateTime.now().toIso8601String(),
        ),
      InstallMode.client => ClientNodeConfig(
          coreId: _clientCoreIdController.text.trim(),
          loginUsername: _operatorLoginController.text.trim(),
        ),
      _ => null,
    };

    final result = await widget.emulator.install(
      mode: _selectedMode,
      baseDirPath: widget.baseDataDir,
      nodeName: _nodeNameController.text,
      coreConfig: coreConfig,
      clientConfig: clientConfig,
      onProgress: (msg, prog) {
        if (!mounted) return;
        setState(() {
          _installMessage = msg;
          _progress = prog;
        });
      },
    );

    if (!mounted) return;
    setState(() => _isInstalling = false);
    await widget.onCompleted(result);
  }

  void _onBackPressed() {
    if (_isInstalling || _stepIndex == 0) return;
    setState(() {
      _validationError = null;
      _stepIndex--;
    });
  }

  @override
  void dispose() {
    _nodeNameController.dispose();
    _sqlHostController.dispose();
    _sqlPortController.dispose();
    _sqlDbController.dispose();
    _sqlUserController.dispose();
    _sqlPasswordController.dispose();
    _coreIdController.dispose();
    _adminPasswordController.dispose();
    _adminPasswordConfirmController.dispose();
    _clientCoreIdController.dispose();
    _operatorLoginController.dispose();
    _operatorPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final steps = _stepTitlesForMode(_selectedMode);
    final isInstallStep = _isInstallStep(_selectedMode, _stepIndex);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Установщик CCTV Engineering Workbench'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(steps.length, (i) {
                    final active = i == _stepIndex;
                    return Chip(
                      label: Text(steps[i]),
                      backgroundColor: active
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                    );
                  }),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    child: _buildCurrentStepBody(context),
                  ),
                ),
                if (_validationError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _validationError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_stepIndex > 0 && !_isInstalling && !isInstallStep)
                      OutlinedButton(
                        onPressed: _onBackPressed,
                        child: const Text('Назад'),
                      )
                    else
                      const SizedBox.shrink(),
                    if (!isInstallStep)
                      FilledButton(
                        onPressed: (_isInstalling ||
                                _isCheckingSql ||
                                _isInstallingSql)
                            ? null
                            : _onNextPressed,
                        child: const Text('Далее'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStepBody(BuildContext context) {
    if (_stepIndex == 0) {
      return _buildModeSelectionStep(context);
    }

    if (_isInstallStep(_selectedMode, _stepIndex)) {
      return _buildInstallProgressStep(context);
    }

    if (_selectedMode == InstallMode.core ||
        _selectedMode == InstallMode.coreAndClient) {
      if (_stepIndex == 1) {
        return _buildCoreSettingsStep(context);
      }
      if (_selectedMode == InstallMode.coreAndClient && _stepIndex == 2) {
        return _buildAdminAccountStep(context);
      }
    }

    if (_selectedMode == InstallMode.client && _stepIndex == 1) {
      return _buildClientOperatorStep(context);
    }

    return const SizedBox.shrink();
  }

  Widget _buildModeSelectionStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Выберите тип установки',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        RadioGroup<InstallMode>(
          groupValue: _selectedMode,
          onChanged: (InstallMode? value) {
            if (_isInstalling || value == null) return;
            setState(() {
              _selectedMode = value;
              _validationError = null;
            });
          },
          child: Column(
            children: InstallMode.values.map((mode) {
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: RadioListTile<InstallMode>(
                  value: mode,
                  title: Row(
                    children: [
                      Text(
                        mode.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 8),
                      Chip(
                        label: Text(mode.isReady ? 'Готово' : 'Заглушка'),
                      ),
                    ],
                  ),
                  subtitle: Text(mode.subtitle),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _nodeNameController,
          decoration: const InputDecoration(
            labelText: 'Имя узла на объекте',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildCoreSettingsStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Настройки Ядра и SQL Server',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  _sqlInstalled ? Icons.check_circle : Icons.warning_amber,
                  color: _sqlInstalled
                      ? Colors.green
                      : Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(_sqlStatusText)),
                if (_isCheckingSql || _isInstallingSql)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else if (!_sqlInstalled)
                  FilledButton.tonal(
                    onPressed: _installSqlServer,
                    child: const Text('Установить SQL Server'),
                  )
                else
                  OutlinedButton(
                    onPressed: _checkSqlOnStart,
                    child: const Text('Проверить снова'),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _coreIdController,
          decoration: const InputDecoration(
            labelText: 'Идентификатор Ядра (для подключения Клиентов) *',
            hintText: 'Например: CORE-EKB-01',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _sqlHostController,
                decoration: const InputDecoration(
                  labelText: 'Хост / экземпляр SQL Server',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _sqlPortController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Порт',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _sqlDbController,
          decoration: const InputDecoration(
            labelText: 'Имя базы данных',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          value: _useWindowsAuth,
          onChanged: (v) => setState(() => _useWindowsAuth = v),
          title: const Text('Аутентификация Windows'),
          contentPadding: EdgeInsets.zero,
        ),
        if (!_useWindowsAuth) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _sqlUserController,
                  decoration: const InputDecoration(
                    labelText: 'Пользователь SQL',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _sqlPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Пароль SQL',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: _isTestingConnection ? null : _testConnection,
              icon: const Icon(Icons.cable),
              label: const Text('Проверить подключение'),
            ),
            const SizedBox(width: 12),
            if (_isTestingConnection)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Expanded(
                child: Text(
                  _connectionStatusText,
                  style: TextStyle(
                    color: _connectionOk == true
                        ? Colors.green
                        : _connectionOk == false
                            ? Theme.of(context).colorScheme.error
                            : null,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildAdminAccountStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Настройка Клиентской части (группа admin)',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'Ядро настроено. Для клиентской части будет создана учётная запись администратора с полными правами.',
        ),
        const SizedBox(height: 14),
        TextFormField(
          initialValue: 'admin',
          readOnly: true,
          decoration: const InputDecoration(
            labelText: 'Имя пользователя (группа admin)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _adminPasswordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Придумайте пароль для admin *',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _adminPasswordConfirmController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Повторите пароль *',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildClientOperatorStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Подключение Клиента к Ядру',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'Укажите идентификатор Ядра и учётные данные пользователя группы operator, созданного администратором.',
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _clientCoreIdController,
          decoration: const InputDecoration(
            labelText: 'Идентификатор Ядра *',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _operatorLoginController,
          decoration: const InputDecoration(
            labelText: 'Логин operator *',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _operatorPasswordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Пароль operator *',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildInstallProgressStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Установка: ${_selectedMode.title}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        LinearProgressIndicator(value: _isInstalling ? _progress : 1.0),
        const SizedBox(height: 12),
        Text(_installMessage),
      ],
    );
  }
}