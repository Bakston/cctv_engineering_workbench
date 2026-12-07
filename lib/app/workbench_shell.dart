import 'package:material_ui/material_ui.dart';
import '../core/models/project_models.dart';
import '../core/services/project_storage_service.dart';
import '../features/projects/project_editor_dialog.dart';
import '../features/projects/projects_view.dart';
import '../features/tools/tool_context.dart';
import '../features/tools/tools_hub_view.dart';

class WorkbenchShell extends StatefulWidget {
  final ProjectRepository projectRepository;

  const WorkbenchShell({
    super.key,
    required this.projectRepository,
  });

  @override
  State<WorkbenchShell> createState() => _WorkbenchShellState();
}

class _WorkbenchShellState extends State<WorkbenchShell> {
  int _sectionIndex = 0; // 0 = Проекты, 1 = Инструменты
  bool _isLoading = true;

  List<Project> _projects = [];
  Project? _selectedProject;
  late ToolLaunchContext _toolContext;

  @override
  void initState() {
    super.initState();
    _toolContext = const ToolLaunchContext(tool: WorkbenchToolType.calculator);
    _initProjects();
  }

  Future<void> _initProjects() async {
    var loaded = await widget.projectRepository.loadProjects();

    if (loaded.isEmpty) {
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
      _selectedProject = loaded.first;
      _isLoading = false;
    });
  }

  Future<void> _createProject() async {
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

  void _openToolWithContext(ToolLaunchContext context) {
    setState(() {
      _toolContext = context;
      _sectionIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pageTitle = _sectionIndex == 0
        ? 'CCTV Engineering Workbench — Проекты'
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final useSideRail = constraints.maxWidth >= 760;

        return Scaffold(
          appBar: AppBar(title: Text(pageTitle)),
          body: Row(
            children: [
              if (useSideRail)
                NavigationRail(
                  selectedIndex: _sectionIndex,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: (index) => setState(() => _sectionIndex = index),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.folder_outlined),
                      selectedIcon: Icon(Icons.folder),
                      label: Text('Проекты'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.build_outlined),
                      selectedIcon: Icon(Icons.build),
                      label: Text('Инструменты'),
                    ),
                  ],
                ),
              if (useSideRail) const VerticalDivider(thickness: 1, width: 1),
              Expanded(child: currentPage),
            ],
          ),
          bottomNavigationBar: useSideRail
              ? null
              : NavigationBar(
                  selectedIndex: _sectionIndex,
                  onDestinationSelected: (index) => setState(() => _sectionIndex = index),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.folder_outlined),
                      selectedIcon: Icon(Icons.folder),
                      label: 'Проекты',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.build_outlined),
                      selectedIcon: Icon(Icons.build),
                      label: 'Инструменты',
                    ),
                  ],
                ),
        );
      },
    );
  }
}