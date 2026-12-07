import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const CctvWorkbenchApp());
}

class CctvWorkbenchApp extends StatelessWidget {
  const CctvWorkbenchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CCTV Engineering Workbench',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
      ),
      home: const EmptyWindowPage(),
    );
  }
}

class EmptyWindowPage extends StatelessWidget {
  const EmptyWindowPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SizedBox.expand(),
    );
  }
}