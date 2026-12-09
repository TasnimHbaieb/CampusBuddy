import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/utils/date_time_picker.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:campus_buddy/widgets/form_sheet.dart';
import 'package:campus_buddy/widgets/priority_selector.dart';
import 'package:flutter/material.dart';

/// Feuille de modification d'une tâche existante.
///
/// La feuille retourne une copie modifiée via `Navigator.pop` ; l'écran de
/// planning se charge ensuite de remplacer la tâche dans sa liste.
class TaskEditorSheet extends StatefulWidget {
  const TaskEditorSheet({required this.task, super.key});

  final StudyTask task;

  @override
  State<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<TaskEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _courseController;
  late TaskPriority _priority;
  late DateTime _due;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _courseController = TextEditingController(text: widget.task.course);
    _priority = widget.task.priority;
    _due = widget.task.due;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _courseController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final DateTime? picked = await pickDateTime(context, _due);
    if (picked == null || !mounted) return;
    setState(() => _due = picked);
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final String course = _courseController.text.trim();
    Navigator.of(context).pop(
      widget.task.copyWith(
        title: _titleController.text.trim(),
        course: course.isEmpty ? 'Général' : course,
        due: _due,
        priority: _priority,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      formKey: _formKey,
      children: <Widget>[
        const SheetHeader(icon: Icons.edit_note, title: 'Modifier la tâche'),
        const SizedBox(height: 12),
        TextFormField(
          controller: _titleController,
          autofocus: true,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Intitulé',
            prefixIcon: Icon(Icons.task_alt),
          ),
          validator: (String? value) {
            if (value == null || value.trim().isEmpty) {
              return 'Saisissez un intitulé.';
            }
            if (value.trim().length < 3) {
              return 'L’intitulé doit contenir au moins 3 caractères.';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _courseController,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Matière (facultatif)',
            prefixIcon: Icon(Icons.book_outlined),
          ),
        ),
        const SizedBox(height: 16),
        PrioritySelector(
          value: _priority,
          onChanged: (TaskPriority value) => setState(() => _priority = value),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _pickDueDate,
          icon: const Icon(Icons.event_outlined),
          label: Text('Échéance : ${formatDueDate(_due)}'),
        ),
        const SizedBox(height: 20),
        SheetActions(onSave: _save),
      ],
    );
  }
}
