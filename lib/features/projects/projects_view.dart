import 'package:material_ui/material_ui.dart';
import '../../core/models/project_models.dart';
import '../tools/tool_context.dart';

class ProjectsView extends StatelessWidget {
  final List<Project> projects;
  final Project? selectedProject;
  final bool isLoading;
  final ValueChanged<Project> onSelectProject;
  final VoidCallback onCreateProject;
  final ValueChanged<Project> onEditProject;
  final ValueChanged<Project> onDeleteProject;
  final ValueChanged<ToolLaunchContext> onLaunchToolForCamera;
  final VoidCallback onAddDemoCamera;

  const ProjectsView({
    super.key,
    required this.projects,
    required this.selectedProject,
    required this.isLoading,
    required this.onSelectProject,
    required this.onCreateProject,
    required this.onEditProject,
    required this.onDeleteProject,
    required this.onLaunchToolForCamera,
    required this.onAddDemoCamera,
  });

  String _stageLabel(ProjectStage stage) {
    switch (stage) {
      case ProjectStage.proposal:
        return 'КП / Проект';
      case ProjectStage.commissioning:
        return 'Монтаж / ПНР';
      case ProjectStage.operation:
        return 'Эксплуатация';
      case ProjectStage.archive:
        return 'Архив';
    }
  }

  String _statusLabel(CameraLifecycleStatus status) {
    switch (status) {
      case CameraLifecycleStatus.planned:
        return 'План (КП)';
      case CameraLifecycleStatus.installed:
        return 'Смонтирована';
      case CameraLifecycleStatus.active:
        return 'В работе';
      case CameraLifecycleStatus.offline:
        return 'Нет связи';
      case CameraLifecycleStatus.maintenance:
        return 'Обслуживание';
      case CameraLifecycleStatus.spare:
        return 'Резерв';
    }
  }

  Future<void> _confirmDelete(BuildContext context, Project project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить проект?'),
        content: Text(
          'Проект «${project.title}» и данные по его камерам (${project.cameras.length} шт.) будут удалены с диска.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      onDeleteProject(project);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (projects.isEmpty || selectedProject == null) {
      return Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.folder_open, size: 48),
                const SizedBox(height: 12),
                Text('Проектов пока нет', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                const Text(
                  'Создайте первый проект для расчёта КП или ведения парка камер на объекте.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onCreateProject,
                  icon: const Icon(Icons.add),
                  label: const Text('Создать проект'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final active = selectedProject!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 820;
        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 320,
                child: _buildProjectsSidebar(context, active),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: _buildProjectDetails(context, active)),
            ],
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildProjectsSidebar(context, active),
            const SizedBox(height: 16),
            _buildProjectDetails(context, active),
          ],
        );
      },
    );
  }

  Widget _buildProjectsSidebar(BuildContext context, Project active) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: onCreateProject,
            icon: const Icon(Icons.add),
            label: const Text('Новый проект'),
          ),
          const SizedBox(height: 10),
          ListView.builder(
            shrinkWrap: true,
            physics: const ClampingScrollPhysics(),
            itemCount: projects.length,
            itemBuilder: (context, index) {
              final project = projects[index];
              final isSelected = project.id == active.id;

              return Card(
                color: isSelected
                    ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.45)
                    : null,
                child: ListTile(
                  selected: isSelected,
                  title: Text(
                    project.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${_stageLabel(project.stage)} • Камер: ${project.cameras.length}'
                    '${project.siteAddress.isNotEmpty ? '\n${project.siteAddress}' : ''}',
                  ),
                  onTap: () => onSelectProject(project),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProjectDetails(BuildContext context, Project active) {
    final totalCost = active.totalEquipmentCost;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(active.title, style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                Chip(label: Text(_stageLabel(active.stage))),
                                if (active.isDirty)
                                  const Chip(label: Text('Локальные изменения')),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => onEditProject(active),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Редактировать'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _confirmDelete(context, active),
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const Text('Удалить'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (active.clientName.isNotEmpty || active.siteAddress.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      [
                        if (active.clientName.isNotEmpty) 'Заказчик: ${active.clientName}',
                        if (active.siteAddress.isNotEmpty) 'Объект: ${active.siteAddress}',
                      ].join(' • '),
                    ),
                  ],
                  if (active.notes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(active.notes, style: Theme.of(context).textTheme.bodyMedium),
                  ],
                  const Divider(height: 24),
                  Wrap(
                    spacing: 24,
                    runSpacing: 12,
                    children: [
                      _statItem('Архив', '${active.archiveDays} дн.'),
                      _statItem('HDD', '${active.hddNominalTb} ТБ'),
                      _statItem(
                        'Мощность камер',
                        '${active.totalCamerasPowerWatts.toStringAsFixed(1)} Вт',
                      ),
                      if (totalCost != null)
                        _statItem(
                          'Оборудование (КП)',
                          '${totalCost.toStringAsFixed(0)} ₽',
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Камеры и точки проекта (${active.cameras.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              FilledButton.tonalIcon(
                onPressed: onAddDemoCamera,
                icon: const Icon(Icons.add),
                label: const Text('Добавить камеру'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (active.cameras.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('В проекте пока нет камер. Добавьте первую точку.'),
              ),
            )
          else
            ...active.cameras.map(
              (cam) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${cam.name}  •  ${cam.location.isEmpty ? 'Точка не указана' : cam.location}',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Chip(label: Text(_statusLabel(cam.status))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${cam.vendor} ${cam.modelName}'.trim().isEmpty
                            ? 'Модель не задана'
                            : '${cam.vendor} ${cam.modelName}'.trim(),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Оптика/видео: ${cam.megapixels} Мп, ${cam.focalLengthMm} мм, цель ${cam.targetDistanceM} м  |  '
                        'Питание: ${cam.powerWatts} Вт, кабель ${cam.cableLengthM} м (${cam.cableCrossSectionMm2} мм²)'
                        '${cam.ipAddress != null ? '  |  IP: ${cam.ipAddress}' : ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => onLaunchToolForCamera(
                              ToolLaunchContext(
                                tool: WorkbenchToolType.calculator,
                                projectId: active.id,
                                projectTitle: active.title,
                                camera: cam,
                              ),
                            ),
                            icon: const Icon(Icons.calculate_outlined, size: 18),
                            label: const Text('Калькулятор'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => onLaunchToolForCamera(
                              ToolLaunchContext(
                                tool: WorkbenchToolType.ping,
                                projectId: active.id,
                                projectTitle: active.title,
                                camera: cam,
                              ),
                            ),
                            icon: const Icon(Icons.network_ping_outlined, size: 18),
                            label: const Text('Пинг'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => onLaunchToolForCamera(
                              ToolLaunchContext(
                                tool: WorkbenchToolType.networkConfig,
                                projectId: active.id,
                                projectTitle: active.title,
                                camera: cam,
                              ),
                            ),
                            icon: const Icon(Icons.settings_ethernet_outlined, size: 18),
                            label: const Text('Сеть камеры'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => onLaunchToolForCamera(
                              ToolLaunchContext(
                                tool: WorkbenchToolType.discovery,
                                projectId: active.id,
                                projectTitle: active.title,
                                camera: cam,
                              ),
                            ),
                            icon: const Icon(Icons.radar_outlined, size: 18),
                            label: const Text('Поиск в LAN'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12)),
        Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
      ],
    );
  }
}