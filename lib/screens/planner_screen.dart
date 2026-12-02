import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/widgets/section_header.dart';
import 'package:campus_buddy/widgets/task_tile.dart';
import 'package:flutter/material.dart';

/// Écran de planning : formulaire réactif + liste de tâches interactive.
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _courseController = TextEditingController();
  List<StudyTask> _tasks = List<StudyTask>.of(MockData.tasks);
  TaskPriority _priority = TaskPriority.medium;

  @override
  void dispose() {
    _titleController.dispose();
    _courseController.dispose();
    super.dispose();
  }

  int get _remaining => _tasks.where((StudyTask task) => !task.isDone).length;

  void _addTask() {
    final String title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saisissez un intitulé de tâche.')),
      );
      return;
    }
    final StudyTask task = StudyTask(
      id: 'task-${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      course: _courseController.text.trim().isEmpty
          ? 'Général'
          : _courseController.text.trim(),
      due: DateTime.now().add(const Duration(days: 3)),
      priority: _priority,
    );
    setState(() {
      _tasks = <StudyTask>[task, ..._tasks];
      _titleController.clear();
      _courseController.clear();
      _priority = TaskPriority.medium;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tâche « ${task.title} » ajoutée.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _toggleTask(StudyTask task, bool value) {
    setState(() {
      _tasks = _tasks
          .map((StudyTask t) => t.id == task.id ? t.copyWith(isDone: value) : t)
          .toList();
    });
  }

  void _deleteTask(StudyTask task) {
    setState(
      () => _tasks = _tasks.where((StudyTask t) => t.id != task.id).toList(),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tâche « ${task.title} » supprimée.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return SafeArea(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          // Contenu centré et limité en largeur sur les écrans de bureau :
          // le formulaire reste lisible au lieu d'être étiré.
          final double width = constraints.maxWidth > 900
              ? 900
              : constraints.maxWidth;
          return Center(
            child: SizedBox(
              width: width,
              height: constraints.maxHeight,
              child: _buildBody(theme),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Row(
            children: <Widget>[
              CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(
                  Icons.calendar_month,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Mon planning',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '$_remaining tâche(s) restante(s)',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: <Widget>[
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      hintText: 'Nouvelle tâche à réaliser',
                      prefixIcon: Icon(Icons.add_task),
                    ),
                    onSubmitted: (_) => _addTask(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _courseController,
                    decoration: const InputDecoration(
                      hintText: 'Matière (facultatif)',
                      prefixIcon: Icon(Icons.book_outlined),
                    ),
                  ),
                  const SizedBox(height: 8),
                  RadioGroup<TaskPriority>(
                    groupValue: _priority,
                    onChanged: (TaskPriority? value) {
                      if (value != null) setState(() => _priority = value);
                    },
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      children: TaskPriority.values
                          .map(
                            (TaskPriority priority) => Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Radio<TaskPriority>(value: priority),
                                Text(
                                  priority.label,
                                  style: theme.textTheme.labelLarge,
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _addTask,
                      icon: const Icon(Icons.add),
                      label: const Text('Ajouter au planning'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SectionHeader(
          title: 'Mes tâches',
          subtitle: 'Double appui : terminer · Glisser : supprimer',
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _tasks.length,
            itemBuilder: (BuildContext context, int index) {
              final StudyTask task = _tasks[index];
              return TaskTile(
                task: task,
                onToggle: (bool value) => _toggleTask(task, value),
                onDelete: () => _deleteTask(task),
              );
            },
          ),
        ),
      ],
    );
  }
}
