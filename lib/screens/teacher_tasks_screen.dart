import 'package:campus_buddy/models/operation_result.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/services/permission_service.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:campus_buddy/widgets/app_snack_bar.dart';
import 'package:campus_buddy/widgets/confirm_dialog.dart';
import 'package:campus_buddy/widgets/empty_state.dart';
import 'package:campus_buddy/widgets/stat_card.dart';
import 'package:campus_buddy/widgets/task_tile.dart';
import 'package:campus_buddy/widgets/teacher_task_sheet.dart';
import 'package:flutter/material.dart';

/// Espace enseignant : publication et suivi de ses propres tâches.
class TeacherTasksScreen extends StatefulWidget {
  const TeacherTasksScreen({super.key});

  @override
  State<TeacherTasksScreen> createState() => _TeacherTasksScreenState();
}

class _TeacherTasksScreenState extends State<TeacherTasksScreen> {
  void _showSnackBar(String message) => showAppSnackBar(context, message);

  Future<void> _openEditor(UserAccount teacher, [StudyTask? task]) async {
    final CampusDataController data = CampusDataScope.of(context);
    final StudyTask? result = await showModalBottomSheet<StudyTask>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext context) => TeacherTaskSheet(
        teacher: teacher,
        classes: data.classes,
        groups: data.groups,
        task: task,
      ),
    );
    if (!mounted || result == null) return;
    final OperationResult operation = task == null
        ? await data.addTask(result)
        : await data.updateTask(result);
    if (!mounted) return;
    if (!operation.isSuccess) {
      _showSnackBar(operation.error ?? 'Enregistrement impossible.');
      return;
    }
    final String target =
        result.groupLabel ?? result.classLabel ?? 'toute la classe';
    _showSnackBar(
      task == null
          ? 'Tâche publiée pour $target. Les étudiants concernés reçoivent '
                'une notification.'
          : 'Publication mise à jour.',
    );
  }

  Future<void> _deleteTask(StudyTask task) async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Supprimer cette publication ?',
      message:
          '« ${task.title} » disparaîtra pour les étudiants de '
          '${task.groupLabel ?? task.classLabel ?? 'la classe'}.',
    );
    if (!confirmed || !mounted) return;
    final StudyTask? removed = await CampusDataScope.of(context)
        .removeTask(task.id);
    if (!mounted) return;
    _showSnackBar(
      removed == null
          ? 'Suppression impossible : cette publication ne vous appartient pas.'
          : 'Publication supprimée.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CampusDataController data = CampusDataScope.of(context);
    final UserAccount? teacher = data.currentUser;
    final bool canPublish = PermissionService.canPublishTask(teacher);
    final List<StudyTask> tasks =
        data.visibleTasks.where((StudyTask task) => task.isPublished).toList()
          ..sort((StudyTask a, StudyTask b) => a.due.compareTo(b.due));
    final int completedStudents = tasks.fold<int>(
      0,
      (int sum, StudyTask task) => sum + task.completedBy.length,
    );
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Icon(
                        Icons.co_present_outlined,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Espace enseignant',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${teacher?.name ?? 'Enseignant'} · '
                            '${teacher == null || teacher.classNames.isEmpty ? 'Toutes les classes' : teacher.classNames.join(', ')}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: StatCard(
                        icon: Icons.campaign_outlined,
                        value: '${tasks.length}',
                        label: 'Publications',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatCard(
                        icon: Icons.groups_outlined,
                        value:
                            '${tasks.map((StudyTask t) => t.groupId ?? t.classId).toSet().length}',
                        label: 'Cibles',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatCard(
                        icon: Icons.task_alt,
                        value: '$completedStudents',
                        label: 'Validations',
                      ),
                    ),
                  ],
                ),
              ),
              if (tasks.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Vous ne pouvez modifier ou supprimer que vos '
                          'propres publications.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (canPublish)
                        FilledButton.icon(
                          onPressed: teacher == null
                              ? null
                              : () => _openEditor(teacher),
                          icon: const Icon(Icons.add),
                          label: const Text('Publier'),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: tasks.isEmpty
                    ? LayoutBuilder(
                        builder:
                            (BuildContext context, BoxConstraints constraints) {
                              // Le contenu de l'état vide peut dépasser la
                              // hauteur restante sur un petit téléphone : il
                              // défile au lieu de déborder.
                              return SingleChildScrollView(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: EmptyState(
                                    icon: Icons.campaign_outlined,
                                    title: 'Aucune publication',
                                    message:
                                        'Créez une tâche avec un titre, une '
                                        'matière, une description, une date '
                                        'limite, une priorité et un groupe.',
                                    action: teacher == null || !canPublish
                                        ? null
                                        : FilledButton.icon(
                                            onPressed: () =>
                                                _openEditor(teacher),
                                            icon: const Icon(Icons.add),
                                            label: const Text(
                                              'Publier une tâche',
                                            ),
                                          ),
                                  ),
                                ),
                              );
                            },
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: tasks.length,
                        itemBuilder: (BuildContext context, int index) {
                          final StudyTask task = tasks[index];
                          return TaskTile(
                            key: ValueKey<String>(task.id),
                            task: task,
                            isDone: false,
                            canToggle: false,
                            canEdit: PermissionService.canEditTask(
                              teacher,
                              task,
                            ),
                            canDelete: PermissionService.canDeleteTask(
                              teacher,
                              task,
                            ),
                            onToggle: (_) {},
                            onEdit: () => _openEditor(teacher!, task),
                            onDelete: () => _deleteTask(task),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
