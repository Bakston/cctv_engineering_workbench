import '../../core/models/project_models.dart';

enum WorkbenchToolType {
  calculator,
  discovery,
  ping,
  networkConfig,
}

class ToolLaunchContext {
  final WorkbenchToolType tool;
  final String? projectId;
  final String? projectTitle;
  final CameraItem? camera;

  const ToolLaunchContext({
    required this.tool,
    this.projectId,
    this.projectTitle,
    this.camera,
  });

  bool get hasCamera => camera != null;
}