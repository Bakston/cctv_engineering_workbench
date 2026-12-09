import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

enum InstallMode {
  core,
  coreAndClient,
  client,
  tools;

  String get title => switch (this) {
        InstallMode.core => 'Ядро',
        InstallMode.coreAndClient => 'Ядро + Клиент',
        InstallMode.client => 'Клиент',
        InstallMode.tools => 'Инструменты',
      };

  String get subtitle => switch (this) {
        InstallMode.core =>
          'Серверное ядро объекта: проверка/установка SQL Server, подключение к БД и идентификатор Ядра',
        InstallMode.coreAndClient =>
          'Ядро и клиентское место: настройка Ядра, создание пароля admin и установка обоих компонентов',
        InstallMode.client =>
          'Клиентская часть: подключение по идентификатору Ядра под учётной записью operator',
        InstallMode.tools =>
          'Инженерные утилиты без настройки при установке; авторизация под user (только чтение данных)',
      };

  bool get isReady => this == InstallMode.core || this == InstallMode.coreAndClient;
}

class SqlServerConfig {
  final bool isSqlInstalled;
  final String host;
  final int port;
  final String databaseName;
  final String username;
  final String password;
  final bool useWindowsAuth;

  const SqlServerConfig({
    this.isSqlInstalled = false,
    this.host = 'localhost',
    this.port = 1433,
    this.databaseName = 'cctv_workbench_core',
    this.username = 'sa',
    this.password = '',
    this.useWindowsAuth = true,
  });

  SqlServerConfig copyWith({
    bool? isSqlInstalled,
    String? host,
    int? port,
    String? databaseName,
    String? username,
    String? password,
    bool? useWindowsAuth,
  }) {
    return SqlServerConfig(
      isSqlInstalled: isSqlInstalled ?? this.isSqlInstalled,
      host: host ?? this.host,
      port: port ?? this.port,
      databaseName: databaseName ?? this.databaseName,
      username: username ?? this.username,
      password: password ?? this.password,
      useWindowsAuth: useWindowsAuth ?? this.useWindowsAuth,
    );
  }

  Map<String, dynamic> toJson() => {
        'isSqlInstalled': isSqlInstalled,
        'host': host,
        'port': port,
        'databaseName': databaseName,
        'username': username,
        'password': password,
        'useWindowsAuth': useWindowsAuth,
      };

  factory SqlServerConfig.fromJson(Map<String, dynamic> json) => SqlServerConfig(
        isSqlInstalled: json['isSqlInstalled'] as bool? ?? false,
        host: (json['host'] as String?) ?? 'localhost',
        port: (json['port'] as int?) ?? 1433,
        databaseName: (json['databaseName'] as String?) ?? 'cctv_workbench_core',
        username: (json['username'] as String?) ?? 'sa',
        password: (json['password'] as String?) ?? '',
        useWindowsAuth: json['useWindowsAuth'] as bool? ?? true,
      );
}

class CoreConfig {
  final String coreId;
  final SqlServerConfig sql;

  const CoreConfig({
    required this.coreId,
    required this.sql,
  });

  Map<String, dynamic> toJson() => {
        'coreId': coreId,
        'sql': sql.toJson(),
      };

  factory CoreConfig.fromJson(Map<String, dynamic> json) => CoreConfig(
        coreId: (json['coreId'] as String?) ?? 'CORE-01',
        sql: SqlServerConfig.fromJson(
          Map<String, dynamic>.from((json['sql'] as Map?) ?? const {}),
        ),
      );
}

class ClientNodeConfig {
  final String coreId;
  final String loginUsername;
  final String? adminPasswordSetAt;

  const ClientNodeConfig({
    required this.coreId,
    required this.loginUsername,
    this.adminPasswordSetAt,
  });

  Map<String, dynamic> toJson() => {
        'coreId': coreId,
        'loginUsername': loginUsername,
        'adminPasswordSetAt': adminPasswordSetAt,
      };

  factory ClientNodeConfig.fromJson(Map<String, dynamic> json) => ClientNodeConfig(
        coreId: (json['coreId'] as String?) ?? 'CORE-01',
        loginUsername: (json['loginUsername'] as String?) ?? 'operator',
        adminPasswordSetAt: json['adminPasswordSetAt'] as String?,
      );
}

class LocalProfileConfig {
  final InstallMode installMode;
  final bool isSetupCompleted;
  final String dataDirectory;
  final String nodeName;
  final CoreConfig? coreConfig;
  final ClientNodeConfig? clientConfig;
  final DateTime? installedAt;

  const LocalProfileConfig({
    required this.installMode,
    required this.isSetupCompleted,
    required this.dataDirectory,
    this.nodeName = 'WORKSTATION-01',
    this.coreConfig,
    this.clientConfig,
    this.installedAt,
  });

  LocalProfileConfig copyWith({
    InstallMode? installMode,
    bool? isSetupCompleted,
    String? dataDirectory,
    String? nodeName,
    CoreConfig? coreConfig,
    ClientNodeConfig? clientConfig,
    DateTime? installedAt,
  }) {
    return LocalProfileConfig(
      installMode: installMode ?? this.installMode,
      isSetupCompleted: isSetupCompleted ?? this.isSetupCompleted,
      dataDirectory: dataDirectory ?? this.dataDirectory,
      nodeName: nodeName ?? this.nodeName,
      coreConfig: coreConfig ?? this.coreConfig,
      clientConfig: clientConfig ?? this.clientConfig,
      installedAt: installedAt ?? this.installedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'installMode': installMode.name,
        'isSetupCompleted': isSetupCompleted,
        'dataDirectory': dataDirectory,
        'nodeName': nodeName,
        'coreConfig': coreConfig?.toJson(),
        'clientConfig': clientConfig?.toJson(),
        'installedAt': installedAt?.toIso8601String(),
      };

  factory LocalProfileConfig.fromJson(Map<String, dynamic> json) {
    final rawMode = json['installMode'] as String? ?? json['role'] as String?;
    final parsedMode = switch (rawMode) {
      'core' || 'server' => InstallMode.core,
      'coreAndClient' => InstallMode.coreAndClient,
      'client' => InstallMode.client,
      'tools' || 'toolOnly' => InstallMode.tools,
      _ => InstallMode.core,
    };

    return LocalProfileConfig(
      installMode: parsedMode,
      isSetupCompleted: json['isSetupCompleted'] as bool? ?? false,
      dataDirectory: (json['dataDirectory'] as String?) ?? '',
      nodeName: (json['nodeName'] as String?) ?? 'WORKSTATION-01',
      coreConfig: json['coreConfig'] != null
          ? CoreConfig.fromJson(
              Map<String, dynamic>.from(json['coreConfig'] as Map),
            )
          : null,
      clientConfig: json['clientConfig'] != null
          ? ClientNodeConfig.fromJson(
              Map<String, dynamic>.from(json['clientConfig'] as Map),
            )
          : null,
      installedAt: json['installedAt'] != null
          ? DateTime.tryParse(json['installedAt'] as String)
          : null,
    );
  }
}

class LocalProfileService {
  static const String _rootFolder = 'cctv_engineering_workbench';
  static const String _fileName = 'local_profile.json';

  Future<String> getBaseDataDirectory() async {
    final supportDir = await getApplicationSupportDirectory();
    return '${supportDir.path}${Platform.pathSeparator}$_rootFolder';
  }

  Future<File> _getProfileFile() async {
    final baseDir = await getBaseDataDirectory();
    return File('$baseDir${Platform.pathSeparator}$_fileName');
  }

  Future<LocalProfileConfig?> load() async {
    final file = await _getProfileFile();
    if (!await file.exists()) return null;
    final content = await file.readAsString(encoding: utf8);
    if (content.trim().isEmpty) return null;
    final map = jsonDecode(content) as Map<String, dynamic>;
    return LocalProfileConfig.fromJson(map);
  }

  Future<void> save(LocalProfileConfig config) async {
    final file = await _getProfileFile();
    await file.parent.create(recursive: true);
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(config.toJson()), encoding: utf8);
  }

  Future<void> reset() async {
    final file = await _getProfileFile();
    if (await file.exists()) {
      await file.delete();
    }
  }
}

class SetupEmulator {
  /// Эмуляция проверки наличия SQL Server на ПК.
  Future<bool> checkSqlServerInstalled() async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!Platform.isWindows) return false;
    final programFiles = Platform.environment['ProgramFiles'] ?? r'C:\Program Files';
    final sqlDir = Directory('$programFiles${Platform.pathSeparator}Microsoft SQL Server');
    return sqlDir.exists();
  }

  /// Эмуляция установки SQL Server на ПК.
  Future<void> installSqlServer({
    void Function(String step, double progress)? onProgress,
  }) async {
    onProgress?.call('Подготовка установщика SQL Server...', 0.25);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    onProgress?.call('Развёртывание служб базы данных...', 0.65);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    onProgress?.call('SQL Server установлен и готов к настройке', 1.0);
  }

  /// Эмуляция проверки подключения к SQL Server.
  Future<bool> testSqlConnection(SqlServerConfig sql) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (sql.host.trim().isEmpty || sql.databaseName.trim().isEmpty) {
      return false;
    }
    if (sql.port <= 0 || sql.port > 65535) {
      return false;
    }
    if (!sql.useWindowsAuth &&
        (sql.username.trim().isEmpty || sql.password.isEmpty)) {
      return false;
    }
    return true;
  }

  /// Эмуляция проверки подключения клиента к Ядру по coreId и учётным данным operator.
  Future<bool> verifyClientOperator({
    required String coreId,
    required String operatorLogin,
    required String operatorPassword,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    return coreId.trim().isNotEmpty &&
        operatorLogin.trim().isNotEmpty &&
        operatorPassword.isNotEmpty;
  }

  /// Основная эмуляция установки выбранного режима.
  Future<LocalProfileConfig> install({
    required InstallMode mode,
    required String baseDirPath,
    required String nodeName,
    CoreConfig? coreConfig,
    ClientNodeConfig? clientConfig,
    void Function(String stepMessage, double progress)? onProgress,
  }) async {
    final modeDir =
        '$baseDirPath${Platform.pathSeparator}modes${Platform.pathSeparator}${mode.name}';

    onProgress?.call('Создание рабочих каталогов (${mode.title})...', 0.2);
    await Directory(modeDir).create(recursive: true);
    await Future<void>.delayed(const Duration(milliseconds: 250));

    switch (mode) {
      case InstallMode.core:
        onProgress?.call('Инициализация БД и идентификатора Ядра...', 0.65);
        await Directory('$modeDir${Platform.pathSeparator}core_data')
            .create(recursive: true);
        await Future<void>.delayed(const Duration(milliseconds: 300));
        break;

      case InstallMode.coreAndClient:
        onProgress?.call('Инициализация Ядра и базы SQL...', 0.45);
        await Directory('$modeDir${Platform.pathSeparator}core_data')
            .create(recursive: true);
        await Future<void>.delayed(const Duration(milliseconds: 250));
        onProgress?.call('Регистрация учётной записи admin и клиента...', 0.75);
        await Directory('$modeDir${Platform.pathSeparator}client_data')
            .create(recursive: true);
        await Future<void>.delayed(const Duration(milliseconds: 250));
        break;

      case InstallMode.client:
        onProgress?.call(
          'Привязка клиента к Ядру ${clientConfig?.coreId ?? ''}...',
          0.65,
        );
        await Directory('$modeDir${Platform.pathSeparator}client_cache')
            .create(recursive: true);
        await Future<void>.delayed(const Duration(milliseconds: 300));
        break;

      case InstallMode.tools:
        onProgress?.call('Подготовка модуля Инструментов...', 0.7);
        await Future<void>.delayed(const Duration(milliseconds: 200));
        break;
    }

    onProgress?.call('Сохранение конфигурации узла...', 0.9);
    await Future<void>.delayed(const Duration(milliseconds: 200));

    final config = LocalProfileConfig(
      installMode: mode,
      isSetupCompleted: true,
      dataDirectory: modeDir,
      nodeName: nodeName.trim().isEmpty ? 'NODE-01' : nodeName.trim(),
      coreConfig: coreConfig,
      clientConfig: clientConfig,
      installedAt: DateTime.now(),
    );

    onProgress?.call('Установка завершена', 1.0);
    return config;
  }
}