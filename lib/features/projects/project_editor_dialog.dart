import 'package:material_ui/material_ui.dart';
import '../../core/models/project_models.dart';

class ProjectEditorDialog extends StatefulWidget {
  final Project? initialProject;

  const ProjectEditorDialog({
    super.key,
    this.initialProject,
  });

  @override
  State<ProjectEditorDialog> createState() => _ProjectEditorDialogState();
}

class _ProjectEditorDialogState extends State<ProjectEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _clientController;
  late final TextEditingController _addressController;
  late final TextEditingController _archiveDaysController;
  late final TextEditingController _hddTbController;
  late final TextEditingController _notesController;
  late ProjectStage _stage;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProject;
    _titleController = TextEditingController(text: p?.title ?? '');
    _clientController = TextEditingController(text: p?.clientName ?? '');
    _addressController = TextEditingController(text: p?.siteAddress ?? '');
    _archiveDaysController = TextEditingController(text: '${p?.archiveDays ?? 30}');
    _hddTbController = TextEditingController(text: '${p?.hddNominalTb ?? 4}');
    _notesController = TextEditingController(text: p?.notes ?? '');
    _stage = p?.stage ?? ProjectStage.proposal;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _clientController.dispose();
    _addressController.dispose();
    _archiveDaysController.dispose();
    _hddTbController.dispose();
    _notesController.dispose();
    super.dispose();
  }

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

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final archiveDays = (int.tryParse(_archiveDaysController.text.trim()) ?? 30).clamp(1, 3650);
    final hddTb = (int.tryParse(_hddTbController.text.trim()) ?? 4).clamp(1, 100);

    final existing = widget.initialProject;
    final result = existing == null
        ? Project(
            id: 'prj-${now.microsecondsSinceEpoch}',
            title: _titleController.text.trim(),
            clientName: _clientController.text.trim(),
            siteAddress: _addressController.text.trim(),
            stage: _stage,
            archiveDays: archiveDays,
            hddNominalTb: hddTb,
            notes: _notesController.text.trim(),
            cameras: const [],
            createdAt: now,
            updatedAt: now,
            syncVersion: 1,
            isDirty: true,
          )
        : existing.copyWith(
            title: _titleController.text.trim(),
            clientName: _clientController.text.trim(),
            siteAddress: _addressController.text.trim(),
            stage: _stage,
            archiveDays: archiveDays,
            hddNominalTb: hddTb,
            notes: _notesController.text.trim(),
            updatedAt: now,
            isDirty: true,
          );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialProject != null;

    return AlertDialog(
      title: Text(isEditing ? 'Редактировать проект' : 'Новый проект'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Название проекта / объекта *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Введите название проекта';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _clientController,
                  decoration: const InputDecoration(
                    labelText: 'Заказчик',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(
                    labelText: 'Адрес / площадка',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<ProjectStage>(
                  initialValue: _stage,
                  decoration: const InputDecoration(
                    labelText: 'Стадия проекта',
                    border: OutlineInputBorder(),
                  ),
                  items: ProjectStage.values
                      .map(
                        (s) => DropdownMenuItem<ProjectStage>(
                          value: s,
                          child: Text(_stageLabel(s)),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _stage = val);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _archiveDaysController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Архив (дней)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _hddTbController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Номинал HDD (ТБ)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Заметки по КП / объекту',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Сохранить' : 'Создать'),
        ),
      ],
    );
  }
}