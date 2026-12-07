import 'package:material_ui/material_ui.dart';
import 'app/theme.dart';
import 'app/workbench_shell.dart';
import 'core/services/project_storage_service.dart';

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
      theme: buildWorkbenchTheme(),
      home: WorkbenchShell(
        projectRepository: LocalJsonProjectRepository(),
      ),
    );
  }
}