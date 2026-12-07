import 'package:material_ui/material_ui.dart';
import '../../core/models/project_models.dart';
import 'tool_context.dart';

class ToolsHubView extends StatelessWidget {
  final ToolLaunchContext activeContext;
  final List<CameraItem> projectCameras;
  final ValueChanged<WorkbenchToolType> onSelectTool;
  final ValueChanged<CameraItem?> onSelectCameraContext;

  const ToolsHubView({
    super.key,
    required this.activeContext,
    required this.projectCameras,
    required this.onSelectTool,
    required this.onSelectCameraContext,
  });

  @override
  Widget build(BuildContext context) {
    final cam = activeContext.camera;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Калькулятор'),
                selected: activeContext.tool == WorkbenchToolType.calculator,
                onSelected: (_) => onSelectTool(WorkbenchToolType.calculator),
              ),
              ChoiceChip(
                label: const Text('Поиск камер'),
                selected: activeContext.tool == WorkbenchToolType.discovery,
                onSelected: (_) => onSelectTool(WorkbenchToolType.discovery),
              ),
              ChoiceChip(
                label: const Text('Пинг и потери'),
                selected: activeContext.tool == WorkbenchToolType.ping,
                onSelected: (_) => onSelectTool(WorkbenchToolType.ping),
              ),
              ChoiceChip(
                label: const Text('Сетевые настройки'),
                selected: activeContext.tool == WorkbenchToolType.networkConfig,
                onSelected: (_) => onSelectTool(WorkbenchToolType.networkConfig),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cam == null
                            ? 'Режим: Быстрый / «горячий» запуск'
                            : 'Контекст камеры: ${cam.name}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (cam != null)
                        TextButton.icon(
                          onPressed: () => onSelectCameraContext(null),
                          icon: const Icon(Icons.close, size: 18),
                          label: const Text('Сбросить камеру'),
                        ),
                    ],
                  ),
                  if (projectCameras.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      initialValue: cam?.id,
                      decoration: const InputDecoration(
                        labelText: 'Подставить параметры камеры из текущего проекта',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Без камеры (ручной / горячий режим)'),
                        ),
                        ...projectCameras.map(
                          (c) => DropdownMenuItem<String?>(
                            value: c.id,
                            child: Text('${c.name} (${c.megapixels} Мп, ${c.focalLengthMm} мм)'),
                          ),
                        ),
                      ],
                      onChanged: (selectedId) {
                        if (selectedId == null) {
                          onSelectCameraContext(null);
                          return;
                        }
                        final found = projectCameras.firstWhere((c) => c.id == selectedId);
                        onSelectCameraContext(found);
                      },
                    ),
                  ],
                  const Divider(height: 24),
                  if (cam != null) ...[
                    Text('Подставленные параметры камеры:', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Text('• Разрешение: ${cam.megapixels} Мп'),
                    Text('• Объектив / дистанция: ${cam.focalLengthMm} мм / ${cam.targetDistanceM} м'),
                    Text('• Мощность: ${cam.powerWatts} Вт'),
                    Text('• Линия питания: ${cam.cableLengthM} м, сечение ${cam.cableCrossSectionMm2} мм²'),
                    Text('• IP-адрес / маска / шлюз: ${cam.ipAddress ?? '—'} / ${cam.subnetMask ?? '—'} / ${cam.gateway ?? '—'}'),
                    const Divider(height: 24),
                  ],
                  _buildToolBody(context, activeContext.tool, cam),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolBody(
    BuildContext context,
    WorkbenchToolType tool,
    CameraItem? cam,
  ) {
    switch (tool) {
      case WorkbenchToolType.calculator:
        return Text(
          cam == null
              ? 'Калькулятор готов к быстрому расчёту архива/HDD, оптики (DORI) и питания/PoE.'
              : 'Калькулятор инициализирован данными камеры «${cam.name}» (${cam.megapixels} Мп, ${cam.focalLengthMm} мм, ${cam.cableLengthM} м).',
        );
      case WorkbenchToolType.discovery:
        return Text(
          cam == null
              ? 'Сканер сети готов к поиску IP-камер в локальной подсети.'
              : 'Поиск в сети с фокусом на текущую точку «${cam.name}» (${cam.ipAddress ?? 'IP ещё не назначен'}).',
        );
      case WorkbenchToolType.ping:
        return Text(
          cam == null
              ? 'Модуль пинга и потерь пакетов готов к проверке выбранного узла или списка камер.'
              : 'Диагностика канала для «${cam.name}» — целевой адрес: ${cam.ipAddress ?? 'не задан'}.',
        );
      case WorkbenchToolType.networkConfig:
        return Text(
          cam == null
              ? 'Редактор сетевых настроек открыт в режиме быстрой настройки камеры.'
              : 'Редактор сетевых параметров для «${cam.name}» (IP: ${cam.ipAddress ?? '—'}, шлюз: ${cam.gateway ?? '—'}).',
        );
    }
  }
}