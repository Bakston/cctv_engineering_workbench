import 'package:material_ui/material_ui.dart';

import '../core/models/project_models.dart';
import '../core/services/auth_service.dart';
import '../core/services/project_storage_service.dart';
import '../core/services/setup_service.dart';
import '../features/auth/users_management_dialog.dart';
import '../features/projects/project_editor_dialog.dart';
import '../features/projects/projects_view.dart';
import '../features/tools/tool_context.dart';
import '../features/tools/tools_hub_view.dart';

class WorkbenchShell extends StatefulWidget {
  final ProjectRepository projectRepository;
  final InstallMode installMode;
  final LocalAuthService? authService;
  final ActiveSession? session;
  final bool isReadOnly;
  final ValueChanged<InstallMode>? onSelectInstallMode;
  final VoidCallback? onOpenSetup;
  final VoidCallback? onLogout;

  const WorkbenchShell({
    super.key,
    required this.projectRepository,
    this.installMode = InstallMode.core,
    this.authService,
    this.session,
    this.isReadOnly = false,
    this.onSelectInstallMode,
    this.onOpenSetup,
    this.onLogout,
  });

  @override
  State<WorkbenchShell> createState() => _WorkbenchShellState();
}

class _WorkbenchShellState extends State<WorkbenchShell> {
  int _sectionIndex = 0; // 0 = Проекты / Оборудование, 1 = Инструменты
  bool _isLoading = true;

  List<Project> _projects = [];
  Project? _selectedProject;
  late ToolLaunchContext _toolContext;

  bool get _effectiveReadOnly =>
      widget.isReadOnly ||
      widget.installMode == InstallMode.tools ||
      widget.session?.role == UserRole.user;

  bool get _isAdmin => widget.session?.role == UserRole.admin;

  @override
  void initState() {
    super.initState();
    final initialTool = widget.installMode == InstallMode.tools
        ? WorkbenchToolType.discovery
        : WorkbenchToolType.calculator;
    _toolContext = ToolLaunchContext(tool: initialTool);
    if (widget.installMode == InstallMode.tools) {
      _sectionIndex = 1;
    }
    _initProjects();
  }

  Future<void> _initProjects() async {
    var loaded = await widget.projectRepository.loadProjects();

    if (loaded.isEmpty && !_effectiveReadOnly) {
      final now = DateTime.now();
      final starter = Project(
        id: 'prj-starter-1',
        title: 'Складской комплекс — корпус А',
        clientName: 'ООО «Логистика»',
        siteAddress: 'г. Екатеринбург',
        stage: ProjectStage.proposal,
        archiveDays: 30,
        hddNominalTb: 6,
        createdAt: now,
        updatedAt: now,
        cameras: [
          CameraItem(
            id: 'cam-1',
            name: 'CAM-01 Въезд ворот',
            location: 'КПП №1',
            status: CameraLifecycleStatus.planned,
            vendor: 'Hikvision',
            modelName: 'DS-2CD2043G2-I',
            megapixels: 4.0,
            focalLengthMm: 4.0,
            targetDistanceM: 15.0,
            powerWatts: 7.5,
            cableLengthM: 65.0,
            cableCrossSectionMm2: 0.20,
            unitPrice: 12500,
            ipAddress: '192.168.10.101',
            subnetMask: '255.255.255.0',
            gateway: '192.168.10.1',
            updatedAt: now,
          ),
        ],
      );
      await widget.projectRepository.upsertProject(starter);
      loaded = [starter];
    }

    if (!mounted) return;
    setState(() {
      _projects = loaded;
      _selectedProject = loaded.isNotEmpty ? loaded.first : null;
      _isLoading = false;
    });
  }

  Future<bool> _guardReadOnly() async {
    if (!_effectiveReadOnly) return false;
    if (!mounted) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Режим просмотра (user / Инструменты): редактирование данных объекта недоступно',
        ),
      ),
    );
    return true;
  }

  Future<void> _createProject() async {
    if (await _guardReadOnly()) return;
    if (!mounted) return;

    final created = await showDialog<Project>(
      context: context,
      builder: (_) => const ProjectEditorDialog(),
    );
    if (created == null) return;

    await widget.projectRepository.upsertProject(created);
    final updatedList = await widget.projectRepository.loadProjects();
    if (!mounted) return;

    setState(() {
      _projects = updatedList;
      _selectedProject = updatedList.firstWhere(
        (p) => p.id == created.id,
        orElse: () => created,
      );
    });
  }

  Future<void> _editProject(Project project) async {
    if (await _guardReadOnly()) return;
    if (!mounted) return;

    final edited = await showDialog<Project>(
      context: context,
      builder: (_) => ProjectEditorDialog(initialProject: project),
    );
    if (edited == null) return;

    await widget.projectRepository.upsertProject(edited);
    final updatedList = await widget.projectRepository.loadProjects();
    if (!mounted) return;

    setState(() {
      _projects = updatedList;
      _selectedProject = updatedList.firstWhere(
        (p) => p.id == edited.id,
        orElse: () => edited,
      );
    });
  }

  Future<void> _deleteProject(Project project) async {
    if (await _guardReadOnly()) return;

    await widget.projectRepository.deleteProject(project.id);
    final updatedList = await widget.projectRepository.loadProjects();
    if (!mounted) return;

    Project? nextSelected;
    if (updatedList.isNotEmpty) {
      nextSelected = updatedList.first;
    }

    setState(() {
      _projects = updatedList;
      _selectedProject = nextSelected;
      if (_toolContext.projectId == project.id) {
        _toolContext = ToolLaunchContext(tool: _toolContext.tool);
      }
    });
  }

  Future<void> _addDemoCamera() async {
    if (await _guardReadOnly()) return;

    final current = _selectedProject;
    if (current == null) return;

    final now = DateTime.now();
    final nextNum = current.cameras.length + 1;
    final newCam = CameraItem(
      id: 'cam-${now.microsecondsSinceEpoch}',
      name: 'CAM-0$nextNum Новая точка',
      location: 'Зона $nextNum',
      status: CameraLifecycleStatus.planned,
      updatedAt: now,
    );

    final updatedProject = current.copyWith(
      cameras: [...current.cameras, newCam],
      updatedAt: now,
      isDirty: true,
    );

    await widget.projectRepository.upsertProject(updatedProject);
    final updatedList = await widget.projectRepository.loadProjects();
    if (!mounted) return;

    setState(() {
      _projects = updatedList;
      _selectedProject = updatedList.firstWhere(
        (p) => p.id == updatedProject.id,
        orElse: () => updatedProject,
      );
    });
  }

  void _openToolWithContext(ToolLaunchContext ctx) {
    setState(() {
      _toolContext = ctx;
      _sectionIndex = 1;
    });
  }

  Future<void> _openUsersDialog() async {
    if (!_isAdmin || widget.authService == null) return;
    await showDialog<void>(
      context: context,
      builder: (_) => UsersManagementDialog(authService: widget.authService!),
    );
  }

  void _handleModeSelection(String value) {
    if (value == 'wizard') {
      if (widget.onOpenSetup != null) {
        widget.onOpenSetup!.call();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Подключите onOpenSetup для запуска установщика'),
          ),
        );
      }
      return;
    }

    if (value == 'users') {
      _openUsersDialog();
      return;
    }

    if (value == 'logout') {
      widget.onLogout?.call();
      return;
    }

    final mode = InstallMode.values.firstWhere(
      (m) => m.name == value,
      orElse: () => widget.installMode,
    );

    if (widget.onSelectInstallMode != null) {
      widget.onSelectInstallMode!.call(mode);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Выбран режим: ${mode.title}')),
      );
    }
  }

  Widget _buildClassicMenuBar(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textStyle = TextStyle(
      fontSize: 12.5,
      color: colorScheme.onSurface.withValues(alpha: 0.9),
    );

    final userLabel = widget.session != null
        ? '${widget.session!.username} (${widget.session!.role.shortLabel})${_effectiveReadOnly ? ' · чтение' : ''}'
        : widget.installMode.title;

    return Container(
      height: 30,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          PopupMenuButton<String>(
            tooltip: 'Файл и проекты',
            offset: const Offset(0, 28),
            onSelected: (value) {
              if (value == 'new_project') {
                _createProject();
              } else if (value == 'projects_tab') {
                setState(() => _sectionIndex = 0);
              }
            },
            itemBuilder: (context) => [
              if (!_effectiveReadOnly)
                const PopupMenuItem<String>(
                  value: 'new_project',
                  child: Text('Новый проект...'),
                ),
              const PopupMenuItem<String>(
                value: 'projects_tab',
                child: Text('Проекты и оборудование'),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text('Файл', style: textStyle),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Режим работы и доступ',
            offset: const Offset(0, 28),
            onSelected: _handleModeSelection,
            itemBuilder: (context) => [
              ...InstallMode.values.map(
                (mode) => PopupMenuItem<String>(
                  value: mode.name,
                  child: Row(
                    children: [
                      Icon(
                        mode == widget.installMode
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(mode.title)),
                    ],
                  ),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'wizard',
                child: Text('Установщик...'),
              ),
              if (_isAdmin && widget.authService != null)
                const PopupMenuItem<String>(
                  value: 'users',
                  child: Text('Пользователи...'),
                ),
              if (widget.onLogout != null)
                const PopupMenuItem<String>(
                  value: 'logout',
                  child: Text('Выйти из учётной записи'),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text('Режим', style: textStyle),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Инструменты',
            offset: const Offset(0, 28),
            onSelected: (value) {
              final tool = WorkbenchToolType.values.firstWhere(
                (t) => t.name == value,
                orElse: () => WorkbenchToolType.calculator,
              );
              _openToolWithContext(
                ToolLaunchContext(
                  tool: tool,
                  projectId: _selectedProject?.id,
                  projectTitle: _selectedProject?.title,
                ),
              );
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'calculator',
                child: Text('Калькулятор'),
              ),
              PopupMenuItem<String>(
                value: 'discovery',
                child: Text('Поиск камер'),
              ),
              PopupMenuItem<String>(
                value: 'ping',
                child: Text('Пинг и потери'),
              ),
              PopupMenuItem<String>(
                value: 'networkConfig',
                child: Text('Сетевые настройки'),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text('Инструменты', style: textStyle),
            ),
          ),
          const Spacer(),
          Text(
            userLabel,
            style: TextStyle(
              fontSize: 11.5,
              color: colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pageTitle = _sectionIndex == 0
        ? 'CCTV Engineering Workbench — ${widget.installMode.title}'
        : 'CCTV Engineering Workbench — Инструменты';

    final currentPage = _sectionIndex == 0
        ? ProjectsView(
            projects: _projects,
            selectedProject: _selectedProject,
            isLoading: _isLoading,
            onSelectProject: (p) => setState(() => _selectedProject = p),
            onCreateProject: _createProject,
            onEditProject: _editProject,
            onDeleteProject: _deleteProject,
            onLaunchToolForCamera: _openToolWithContext,
            onAddDemoCamera: _addDemoCamera,
          )
        : ToolsHubView(
            activeContext: _toolContext,
            projectCameras: _selectedProject?.cameras ?? const [],
            onSelectTool: (tool) => setState(() {
              _toolContext = ToolLaunchContext(
                tool: tool,
                projectId: _selectedProject?.id,
                projectTitle: _selectedProject?.title,
                camera: _toolContext.camera,
              );
            }),
            onSelectCameraContext: (cam) => setState(() {
              _toolContext = ToolLaunchContext(
                tool: _toolContext.tool,
                projectId: _selectedProject?.id,
                projectTitle: _selectedProject?.title,
                camera: cam,
              );
            }),
          );

    return Scaffold(
      appBar: AppBar(title: Text(pageTitle)),
      body: Column(
        children: [
          _buildClassicMenuBar(context),
          Expanded(child: currentPage),
        ],
      ),
    );
  }
}