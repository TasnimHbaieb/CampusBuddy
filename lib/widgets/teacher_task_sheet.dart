import 'package:campus_buddy/models/school_class.dart';
import 'package:campus_buddy/models/school_group.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/utils/date_time_picker.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:campus_buddy/widgets/form_sheet.dart';
import 'package:campus_buddy/widgets/priority_selector.dart';
import 'package:flutter/material.dart';

/// Feuille de publication d'une tâche par un enseignant.
///
/// Les classes proposées sont uniquement celles affectées à l'enseignant par
/// l'administration. Le groupe est optionnel : sans groupe, la publication
/// cible toute la classe.
class TeacherTaskSheet extends StatefulWidget {
  const TeacherTaskSheet({
    required this.teacher,
    required this.classes,
    required this.groups,
    this.task,
    super.key,
  });

  final UserAccount teacher;
  final List<SchoolClass> classes;
  final List<SchoolGroup> groups;
  final StudyTask? task;

  @override
  State<TeacherTaskSheet> createState() => _TeacherTaskSheetState();
}

class _TeacherTaskSheetState extends State<TeacherTaskSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _courseController;
  late final TextEditingController _descriptionController;
  late TaskPriority _priority;
  late DateTime _due;
  String? _classId;
  String? _groupId;

  List<SchoolClass> get _allowedClasses {
    if (widget.teacher.classIds.isEmpty) return widget.classes;
    return widget.classes
        .where((SchoolClass item) => widget.teacher.classIds.contains(item.id))
        .toList();
  }

  List<SchoolGroup> get _availableGroups => widget.groups
      .where((SchoolGroup group) => group.classId == _classId)
      .toList();

  @override
  void initState() {
    super.initState();
    final StudyTask? task = widget.task;
    _titleController = TextEditingController(text: task?.title ?? '');
    _courseController = TextEditingController(text: task?.course ?? '');
    _descriptionController = TextEditingController(
      text: task?.description ?? '',
    );
    _priority = task?.priority ?? TaskPriority.medium;
    _due = task?.due ?? DateTime.now().add(const Duration(days: 7, hours: 2));
    final List<SchoolClass> allowed = _allowedClasses;
    _classId = task?.classId;
    if (_classId == null ||
        !allowed.any((SchoolClass item) => item.id == _classId)) {
      _classId = allowed.isEmpty ? null : allowed.first.id;
    }
    _groupId = task?.groupId;
    if (_groupId != null &&
        !widget.groups.any((SchoolGroup item) => item.id == _groupId)) {
      _groupId = null;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _courseController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final DateTime? picked = await pickDateTime(
      context,
      _due,
      dateHelp: 'Date limite',
      timeHelp: 'Heure limite',
    );
    if (picked == null || !mounted) return;
    setState(() => _due = picked);
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_classId == null) return;
    final StudyTask? initial = widget.task;
    final SchoolClass? schoolClass = _allowedClasses
        .where((SchoolClass item) => item.id == _classId)
        .firstOrNull;
    final SchoolGroup? group = widget.groups
        .where((SchoolGroup item) => item.id == _groupId)
        .firstOrNull;
    final StudyTask task = StudyTask(
      id: initial?.id ?? 'task-${DateTime.now().microsecondsSinceEpoch}',
      title: _titleController.text.trim(),
      course: _courseController.text.trim(),
      description: _descriptionController.text.trim(),
      due: _due,
      priority: _priority,
      ownerId: widget.teacher.id,
      classId: _classId,
      className: schoolClass?.name,
      groupId: group?.id,
      groupName: group?.name,
      teacherName: widget.teacher.name,
      isPublished: true,
      completedBy: initial?.completedBy ?? const <String>{},
      createdAt: initial?.createdAt,
    );
    Navigator.of(context).pop(task);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<SchoolClass> allowed = _allowedClasses;
    return FormSheet(
      formKey: _formKey,
      children: <Widget>[
        SheetHeader(
          icon: Icons.campaign_outlined,
          title: widget.task == null
              ? 'Publier une tâche'
              : 'Modifier la publication',
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _titleController,
          autofocus: true,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Titre',
            prefixIcon: Icon(Icons.task_alt),
          ),
          validator: (String? value) {
            final String title = value?.trim() ?? '';
            if (title.length < 3) {
              return 'L’intitulé doit contenir au moins 3 caractères.';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _courseController,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Matière',
            prefixIcon: Icon(Icons.book_outlined),
          ),
          validator: (String? value) =>
              (value?.trim().isEmpty ?? true) ? 'Saisissez une matière.' : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _descriptionController,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Description',
            alignLabelWithHint: true,
            prefixIcon: Icon(Icons.notes),
          ),
          validator: (String? value) => (value?.trim().isEmpty ?? true)
              ? 'Saisissez une description.'
              : null,
        ),
        const SizedBox(height: 12),
        if (allowed.isEmpty)
          Card(
            color: theme.colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Aucune classe ne vous est affectée. Contactez '
                'l’administration.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
          )
        else ...<Widget>[
          DropdownButtonFormField<String>(
            initialValue: _classId,
            decoration: const InputDecoration(
              labelText: 'Classe concernée',
              prefixIcon: Icon(Icons.school_outlined),
            ),
            items: <DropdownMenuItem<String>>[
              for (final SchoolClass schoolClass in allowed)
                DropdownMenuItem<String>(
                  value: schoolClass.id,
                  child: Text(schoolClass.name),
                ),
            ],
            onChanged: (String? value) {
              setState(() {
                _classId = value;
                _groupId = null;
              });
            },
            validator: (String? value) =>
                value == null ? 'Choisissez une classe.' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _groupId,
            decoration: const InputDecoration(
              labelText: 'Groupe (facultatif)',
              prefixIcon: Icon(Icons.groups_outlined),
            ),
            items: <DropdownMenuItem<String?>>[
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Toute la classe'),
              ),
              for (final SchoolGroup group in _availableGroups)
                DropdownMenuItem<String?>(
                  value: group.id,
                  child: Text(group.name),
                ),
            ],
            onChanged: (String? value) => setState(() => _groupId = value),
          ),
        ],
        const SizedBox(height: 12),
        PrioritySelector(
          value: _priority,
          onChanged: (TaskPriority value) => setState(() => _priority = value),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _pickDueDate,
          icon: const Icon(Icons.event_outlined),
          label: Text('Date limite : ${formatDueDate(_due)}'),
        ),
        const SizedBox(height: 20),
        SheetActions(
          onSave: _save,
          saveIcon: Icons.publish,
          saveLabel: widget.task == null ? 'Publier' : 'Enregistrer',
          saveEnabled: allowed.isNotEmpty,
        ),
      ],
    );
  }
}
