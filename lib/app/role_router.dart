import 'package:material_ui/material_ui.dart';

import '../core/services/auth_service.dart';
import '../core/services/project_storage_service.dart';
import '../core/services/setup_service.dart';
import '../features/auth/auth_screen.dart';
import 'workbench_shell.dart';

class RoleRouter extends StatelessWidget {
  final LocalProfileConfig config;
  final ProjectRepository projectRepository;
  final LocalAuthService authService;
  final ActiveSession? session;
  final ValueChanged<ActiveSession> onAuthenticated;
  final ValueChanged<InstallMode>? onSelectInstallMode;
  final VoidCallback? onOpenSetup;
  final VoidCallback? onLogout;

  const RoleRouter({
    super.key,
    required this.config,
    required this.projectRepository,
    required this.authService,
    required this.onAuthenticated,
    this.session,
    this.onSelectInstallMode,
    this.onOpenSetup,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final mode = config.installMode;

    if (session == null) {
      final defaultCoreId =
          config.coreConfig?.coreId ?? config.clientConfig?.coreId;
      return AuthScreen(
        installMode: mode,
        defaultCoreId: defaultCoreId,
        authService: authService,
        onOpenSetup: onOpenSetup,
        onAuthenticated: onAuthenticated,
      );
    }

    final isReadOnly =
        session!.isReadOnly ||
        mode == InstallMode.tools ||
        session!.role == UserRole.user;

    return WorkbenchShell(
      projectRepository: projectRepository,
      installMode: mode,
      authService: authService,
      session: session,
      isReadOnly: isReadOnly,
      onSelectInstallMode: onSelectInstallMode,
      onOpenSetup: onOpenSetup,
      onLogout: onLogout,
    );
  }
}