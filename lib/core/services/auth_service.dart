import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:path_provider/path_provider.dart';
import 'setup_service.dart';

enum UserRole {
  admin,
  operator,
  user;

  String get title => switch (this) {
        UserRole.admin => 'Администратор (admin)',
        UserRole.operator => 'Оператор (operator)',
        UserRole.user => 'Инженер / Техник (user)',
      };

  String get shortLabel => switch (this) {
        UserRole.admin => 'admin',
        UserRole.operator => 'operator',
        UserRole.user => 'user',
      };

  String get permissionsSummary => switch (this) {
        UserRole.admin =>
          'Полные права: управление проектами, оборудованием, пользователями и настройками Ядра',
        UserRole.operator =>
          'Работа в Клиентской части и Инструментах: ведение рабочих данных и диагностика',
        UserRole.user =>
          'Только чтение: просмотр списка оборудования на объекте и общих данных + Инструменты (без редактирования)',
      };

  bool get canEditProjectData =>
      this == UserRole.admin || this == UserRole.operator;

  bool get canManageUsersAndSystem => this == UserRole.admin;

  bool get canViewEquipmentCatalog => true;
}

class UserAccount {
  final String id;
  final String username;
  final String displayName;
  final UserRole role;
  final String passwordHash;
  final String salt;
  final bool isActive;
  final DateTime createdAt;

  const UserAccount({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
    required this.passwordHash,
    required this.salt,
    this.isActive = true,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'displayName': displayName,
        'role': role.name,
        'passwordHash': passwordHash,
        'salt': salt,
        'isActive': isActive,
        'createdAt': createdAt.toIso8601String(),
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    final rawRole = json['role'] as String?;
    final role = UserRole.values.firstWhere(
      (r) => r.name == rawRole,
      orElse: () => UserRole.user,
    );
    return UserAccount(
      id: (json['id'] as String?) ?? '',
      username: (json['username'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? '',
      role: role,
      passwordHash: (json['passwordHash'] as String?) ?? '',
      salt: (json['salt'] as String?) ?? '',
      isActive: (json['isActive'] as bool?) ?? true,
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class ActiveSession {
  final String userId;
  final String username;
  final String displayName;
  final UserRole role;
  final InstallMode installMode;
  final String? coreId;
  final bool isReadOnly;
  final DateTime authenticatedAt;

  const ActiveSession({
    required this.userId,
    required this.username,
    required this.displayName,
    required this.role,
    required this.installMode,
    this.coreId,
    required this.isReadOnly,
    required this.authenticatedAt,
  });

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'username': username,
        'displayName': displayName,
        'role': role.name,
        'installMode': installMode.name,
        'coreId': coreId,
        'isReadOnly': isReadOnly,
        'authenticatedAt': authenticatedAt.toIso8601String(),
      };

  factory ActiveSession.fromJson(Map<String, dynamic> json) {
    final rawRole = json['role'] as String?;
    final role = UserRole.values.firstWhere(
      (r) => r.name == rawRole,
      orElse: () => UserRole.user,
    );

    final rawMode = json['installMode'] as String?;
    final mode = InstallMode.values.firstWhere(
      (m) => m.name == rawMode,
      orElse: () => InstallMode.core,
    );

    return ActiveSession(
      userId: (json['userId'] as String?) ?? '',
      username: (json['username'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? '',
      role: role,
      installMode: mode,
      coreId: json['coreId'] as String?,
      isReadOnly: (json['isReadOnly'] as bool?) ?? (role == UserRole.user),
      authenticatedAt:
          DateTime.tryParse((json['authenticatedAt'] as String?) ?? '') ??
              DateTime.now(),
    );
  }
}

class LocalAuthService {
  static const String _rootFolder = 'cctv_engineering_workbench';
  static const String _usersFileName = 'users.json';
  static const String _sessionFileName = 'session.json';

  Future<Directory> _authDirectory() async {
    final supportDir = await getApplicationSupportDirectory();
    final dir = Directory(
      '${supportDir.path}${Platform.pathSeparator}$_rootFolder${Platform.pathSeparator}auth',
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _usersFile() async {
    final dir = await _authDirectory();
    return File('${dir.path}${Platform.pathSeparator}$_usersFileName');
  }

  Future<File> _sessionFile() async {
    final dir = await _authDirectory();
    return File('${dir.path}${Platform.pathSeparator}$_sessionFileName');
  }

  String _generateSalt([int length = 16]) {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rng = Random.secure();
    return List.generate(length, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  /// Детерминированный локальный дайджест с солью (без внешних пакетов).
  String _hashPassword(String password, String salt) {
    var hash = 0x811c9dc5;
    final data = utf8.encode('$salt::$password::cctv_workbench_v1');
    for (final byte in data) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    // Дополнительное перемешивание для устойчивости
    var mix = hash;
    for (var i = 0; i < 64; i++) {
      mix = ((mix << 5) - mix + i + data.length) & 0xffffffff;
      hash ^= mix;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  Future<List<UserAccount>> loadUsers() async {
    final file = await _usersFile();
    if (!await file.exists()) return const [];
    final raw = await file.readAsString(encoding: utf8);
    if (raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .map((e) => UserAccount.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _saveUsers(List<UserAccount> users) async {
    final file = await _usersFile();
    final tmp = File('${file.path}.tmp');
    final payload = const JsonEncoder.withIndent('  ')
        .convert(users.map((u) => u.toJson()).toList());
    await tmp.writeAsString(payload, encoding: utf8, flush: true);
    if (await file.exists()) {
      await file.delete();
    }
    await tmp.rename(file.path);
  }

  Future<UserAccount> registerUser({
    required String username,
    required String displayName,
    required String password,
    required UserRole role,
  }) async {
    final cleanUsername = username.trim();
    if (cleanUsername.isEmpty) {
      throw ArgumentError('Логин не может быть пустым');
    }
    if (password.length < 4) {
      throw ArgumentError('Пароль должен содержать не менее 4 символов');
    }

    final users = List<UserAccount>.from(await loadUsers());
    final exists = users.any(
      (u) => u.username.toLowerCase() == cleanUsername.toLowerCase(),
    );
    if (exists) {
      throw StateError('Пользователь с логином «$cleanUsername» уже существует');
    }

    final salt = _generateSalt();
    final now = DateTime.now();
    final account = UserAccount(
      id: 'usr-${now.microsecondsSinceEpoch}',
      username: cleanUsername,
      displayName:
          displayName.trim().isEmpty ? cleanUsername : displayName.trim(),
      role: role,
      passwordHash: _hashPassword(password, salt),
      salt: salt,
      isActive: true,
      createdAt: now,
    );

    users.add(account);
    await _saveUsers(users);
    return account;
  }

  /// Создаёт или обновляет учётную запись admin при установке «Ядро + Клиент».
  Future<UserAccount> upsertAdminFromSetup({
    required String password,
    String displayName = 'Администратор объекта',
  }) async {
    final users = List<UserAccount>.from(await loadUsers());
    final existingIndex = users.indexWhere(
      (u) => u.username.toLowerCase() == 'admin',
    );
    final salt = _generateSalt();
    final hash = _hashPassword(password, salt);
    final now = DateTime.now();

    if (existingIndex >= 0) {
      final updated = UserAccount(
        id: users[existingIndex].id,
        username: 'admin',
        displayName: displayName,
        role: UserRole.admin,
        passwordHash: hash,
        salt: salt,
        isActive: true,
        createdAt: users[existingIndex].createdAt,
      );
      users[existingIndex] = updated;
      await _saveUsers(users);
      return updated;
    }

    final created = UserAccount(
      id: 'usr-admin-${now.microsecondsSinceEpoch}',
      username: 'admin',
      displayName: displayName,
      role: UserRole.admin,
      passwordHash: hash,
      salt: salt,
      isActive: true,
      createdAt: now,
    );
    users.add(created);
    await _saveUsers(users);
    return created;
  }

  Future<UserAccount?> authenticate({
    required String username,
    required String password,
    UserRole? expectedRole,
  }) async {
    final users = await loadUsers();
    final cleanLogin = username.trim().toLowerCase();

    for (final user in users) {
      if (!user.isActive) continue;
      if (user.username.toLowerCase() != cleanLogin) continue;
      if (expectedRole != null && user.role != expectedRole) continue;
      if (_hashPassword(password, user.salt) == user.passwordHash) {
        return user;
      }
    }
    return null;
  }

  Future<ActiveSession> createSession({
    required UserAccount user,
    required InstallMode installMode,
    String? coreId,
  }) async {
    final readOnly =
        installMode == InstallMode.tools || user.role == UserRole.user;

    final session = ActiveSession(
      userId: user.id,
      username: user.username,
      displayName: user.displayName,
      role: user.role,
      installMode: installMode,
      coreId: coreId,
      isReadOnly: readOnly,
      authenticatedAt: DateTime.now(),
    );

    final file = await _sessionFile();
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      const JsonEncoder.withIndent('  ').convert(session.toJson()),
      encoding: utf8,
      flush: true,
    );
    if (await file.exists()) {
      await file.delete();
    }
    await tmp.rename(file.path);
    return session;
  }

  Future<ActiveSession?> loadSession() async {
    final file = await _sessionFile();
    if (!await file.exists()) return null;
    final raw = await file.readAsString(encoding: utf8);
    if (raw.trim().isEmpty) return null;
    try {
      return ActiveSession.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clearSession() async {
    final file = await _sessionFile();
    if (await file.exists()) {
      await file.delete();
    }
  }
}