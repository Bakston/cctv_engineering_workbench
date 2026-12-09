import 'package:material_ui/material_ui.dart';

import 'app/role_router.dart';
import 'core/services/auth_service.dart';
import 'core/services/project_storage_service.dart';
import 'core/services/setup_service.dart';
import 'features/setup/setup_wizard_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CctvWorkbenchApp());
}

class CctvWorkbenchApp extends StatelessWidget {
  const CctvWorkbenchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CCTV Engineering Workbench',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const AppEntryGate(),
    );
  }
}

class AppEntryGate extends StatefulWidget {
  const AppEntryGate({super.key});

  @override
  State<AppEntryGate> createState() => _AppEntryGateState();
}

class _AppEntryGateState extends State<AppEntryGate> {
  final LocalProfileService _profileService = LocalProfileService();
  final LocalAuthService _authService = LocalAuthService();
  final SetupEmulator _setupEmulator = SetupEmulator();
  final ProjectRepository _projectRepository = LocalJsonProjectRepository();

  bool _isBooting = true;
  String _baseDataDir = '';
  LocalProfileConfig? _profile;
  ActiveSession? _session;
  bool _forceWizard = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final baseDir = await _profileService.getBaseDataDirectory();
    final profile = await _profileService.load();
    final session = await _authService.loadSession();

    if (!mounted) return;
    setState(() {
      _baseDataDir = baseDir;
      _profile = profile;
      _session =
          (profile != null &&
                  session != null &&
                  session.installMode == profile.installMode)
              ? session
              : null;
      _forceWizard = false;
      _isBooting = false;
    });
  }

  Future<void> _handleSetupCompleted(LocalProfileConfig newConfig) async {
    await _profileService.save(newConfig);

    if (newConfig.installMode == InstallMode.coreAndClient &&
        newConfig.clientConfig?.loginUsername == 'admin') {
      await _authService.upsertAdminFromSetup(password: 'admin1234');
    }

    if (newConfig.installMode == InstallMode.client &&
        newConfig.clientConfig != null) {
      final existing = await _authService.loadUsers();
      final hasLogin = existing.any(
        (u) =>
            u.username.toLowerCase() ==
            newConfig.clientConfig!.loginUsername.toLowerCase(),
      );
      if (!hasLogin) {
        try {
          await _authService.registerUser(
            username: newConfig.clientConfig!.loginUsername,
            displayName: 'Оператор объекта',
            password: 'operator',
            role: UserRole.operator,
          );
        } catch (_) {}
      }
    }

    if (!mounted) return;
    setState(() {
      _profile = newConfig;
      _session = null;
      _forceWizard = false;
    });
  }

  Future<void> _handleSelectInstallMode(InstallMode mode) async {
    final current = _profile;
    if (current == null || current.installMode == mode) return;

    final updatedProfile = current.copyWith(installMode: mode);
    await _profileService.save(updatedProfile);
    await _authService.clearSession();

    if (!mounted) return;
    setState(() {
      _profile = updatedProfile;
      _session = null;
    });
  }

  Future<void> _handleLogout() async {
    await _authService.clearSession();
    if (!mounted) return;
    setState(() => _session = null);
  }

  void _openWizard() {
    setState(() => _forceWizard = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_isBooting) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final profile = _profile;
    if (profile == null || !profile.isSetupCompleted || _forceWizard) {
      return SetupWizardScreen(
        baseDataDir: _baseDataDir,
        currentConfig: profile,
        emulator: _setupEmulator,
        onCompleted: _handleSetupCompleted,
      );
    }

    return RoleRouter(
      config: profile,
      projectRepository: _projectRepository,
      authService: _authService,
      session: _session,
      onAuthenticated: (session) {
        setState(() => _session = session);
      },
      onSelectInstallMode: _handleSelectInstallMode,
      onOpenSetup: _openWizard,
      onLogout: _handleLogout,
    );
  }
}