import 'package:campus_buddy/models/operation_result.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/services/permission_service.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:campus_buddy/utils/date_time_picker.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:campus_buddy/widgets/app_snack_bar.dart';
import 'package:campus_buddy/widgets/empty_state.dart';
import 'package:campus_buddy/widgets/priority_selector.dart';
import 'package:campus_buddy/widgets/section_header.dart';
import 'package:campus_buddy/widgets/task_editor_sheet.dart';
import 'package:campus_buddy/widgets/task_notifications.dart';
import 'package:campus_buddy/widgets/task_tile.dart';
import 'package:flutter/material.dart';

/// Écran de planning : formulaire réactif, progression et liste interactive.
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({this.onOpenAssistant, this.clock, super.key});

  /// Ouvre l'assistant depuis l'en-tête de la liste des tâches.
  final VoidCallback? onOpenAssistant;

  /// Horloge injectée par les tests et les captures pour rendre la date
  /// d'échéance par défaut déterministe.
  final DateTime Function()? clock;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _courseController = TextEditingController();
  final FocusNode _titleFocus = FocusNode();
  TaskPriority _priority = TaskPriority.medium;
  late DateTime _dueDate = _defaultDueDate();

  @override
  void dispose() {
    _titleController.dispose();
    _courseController.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  DateTime _defaultDueDate() {
    final DateTime now = (widget.clock ?? DateTime.now)();
    final DateTime target = now.add(const Duration(days: 3));
    return DateTime(target.year, target.month, target.day, 18);
  }

  int _remaining(List<StudyTask> tasks, String userId) =>
      tasks.where((StudyTask task) => !task.isDoneFor(userId)).length;

  double _progress(List<StudyTask> tasks, String userId) {
    if (tasks.isEmpty) return 0;
    return (tasks.length - _remaining(tasks, userId)) / tasks.length;
  }

  List<StudyTask> _sortedTasks(List<StudyTask> tasks, String userId) {
    final List<StudyTask> sorted = List<StudyTask>.of(tasks)
      ..sort((StudyTask a, StudyTask b) {
        final bool doneA = a.isDoneFor(userId);
        final bool doneB = b.isDoneFor(userId);
        if (doneA != doneB) return doneA ? 1 : -1;
        final int byPriority = b.priority.index.compareTo(a.priority.index);
        if (byPriority != 0) return byPriority;
        return a.due.compareTo(b.due);
      });
    return sorted;
  }

  void _showSnackBar(String message, {SnackBarAction? action}) =>
      showAppSnackBar(context, message, action: action);

  Future<void> _pickDueDate() async {
    final DateTime? picked = await pickDateTime(context, _dueDate);
    if (picked == null || !mounted) return;
    setState(() => _dueDate = picked);
  }

  Future<void> _addTask() async {
    final CampusDataController data = CampusDataScope.of(context);
    final UserAccount? user = data.currentUser;
    if (user == null || !PermissionService.canManageProfile(user)) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final String course = _courseController.text.trim();
    final StudyTask task = StudyTask(
      id: 'task-${DateTime.now().microsecondsSinceEpoch}',
      title: _titleController.text.trim(),
      course: course.isEmpty ? 'Général' : course,
      due: _dueDate,
      priority: _priority,
      ownerId: user.id,
    );
    final OperationResult result = await data.addTask(task);
    if (!mounted) return;
    if (!result.isSuccess) {
      _showSnackBar(result.error ?? 'Ajout impossible.');
      return;
    }
    setState(() {
      _titleController.clear();
      _courseController.clear();
      _priority = TaskPriority.medium;
      _dueDate = _defaultDueDate();
    });
    _showSnackBar('Tâche « ${task.title} » ajoutée.');
  }

  Future<void> _openNotifications(List<StudyTask> tasks) async {
    final CampusDataController data = CampusDataScope.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext context) => TaskNotificationsSheet(tasks: tasks),
    );
    if (!mounted) return;
    // La lecture est enregistrée à la fermeture du panneau : le bandeau et la
    // pastille disparaissent, et l'information reste acquise après reconnexion.
    await data.markTaskNotificationsRead(tasks);
  }

  Future<void> _toggleTask(StudyTask task, bool value) async {
    final CampusDataController data = CampusDataScope.of(context);
    final OperationResult result = await data.toggleTask(task.id, value);
    if (!mounted || result.isSuccess) return;
    _showSnackBar(result.error ?? 'Mise à jour impossible.');
  }

  Future<void> _editTask(StudyTask task) async {
    final CampusDataController data = CampusDataScope.of(context);
    if (!PermissionService.canEditTask(data.currentUser, task)) return;
    if (task.isPublished) return;
    final StudyTask? updated = await showModalBottomSheet<StudyTask>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext context) => TaskEditorSheet(task: task),
    );
    if (updated == null || !mounted) return;
    final OperationResult result = await data.updateTask(updated);
    if (!mounted) return;
    _showSnackBar(
      result.isSuccess
          ? 'Tâche « ${updated.title} » modifiée.'
          : (result.error ?? 'Modification impossible.'),
    );
  }

  Future<void> _deleteTask(StudyTask task) async {
    final CampusDataController data = CampusDataScope.of(context);
    if (!PermissionService.canDeleteTask(data.currentUser, task)) return;
    final int index = data.tasks.indexWhere((StudyTask t) => t.id == task.id);
    if (index < 0) return;
    final StudyTask? removed = await data.removeTask(task.id);
    if (!mounted) return;
    if (removed == null) {
      _showSnackBar('Suppression impossible.');
      return;
    }
    _showSnackBar(
      'Tâche « ${task.title} » supprimée.',
      action: SnackBarAction(
        label: 'Annuler',
        onPressed: () {
          if (!mounted) return;
          CampusDataScope.of(context).insertTask(index, task);
        },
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
            child: SizedBox(width: width, child: _buildBody(theme)),
          );
        },
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    final CampusDataController data = CampusDataScope.of(context);
    final UserAccount? user = data.currentUser;
    final String userId = user?.id ?? '';
    final bool canManageTasks = PermissionService.canManageProfile(user);
    final List<StudyTask> allTasks = data.visibleTasks;
    final List<StudyTask> tasks = _sortedTasks(allTasks, userId);
    final List<StudyTask> notifications = data.unreadPublishedTasks;
    final int remaining = _remaining(allTasks, userId);
    final int done = allTasks.length - remaining;
    final double progress = _progress(allTasks, userId);
    return CustomScrollView(
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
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
                        remaining == 0
                            ? 'Toutes les tâches sont terminées'
                            : '$remaining tâche${remaining > 1 ? 's' : ''} restante${remaining > 1 ? 's' : ''}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      '$done / ${allTasks.length} terminées',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${(progress * 100).round()} %',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(value: progress, minHeight: 7),
                ),
              ],
            ),
          ),
        ),
        if (notifications.isNotEmpty)
          SliverToBoxAdapter(
            child: TaskNotificationBanner(
              tasks: notifications,
              onOpen: () => _openNotifications(notifications),
            ),
          ),
        if (canManageTasks)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: <Widget>[
                        TextFormField(
                          controller: _titleController,
                          focusNode: _titleFocus,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'Nouvelle tâche à réaliser',
                            prefixIcon: Icon(Icons.add_task),
                          ),
                          validator: (String? value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Saisissez un intitulé de tâche.';
                            }
                            if (value.trim().length < 3) {
                              return 'L’intitulé doit contenir au moins 3 caractères.';
                            }
                            return null;
                          },
                          onFieldSubmitted: (_) => _addTask(),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _courseController,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            hintText: 'Matière (facultatif)',
                            prefixIcon: Icon(Icons.book_outlined),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _pickDueDate,
                            icon: const Icon(Icons.event_outlined, size: 20),
                            label: Text(
                              'Échéance : ${formatDueDate(_dueDate)}',
                              style: theme.textTheme.labelLarge,
                            ),
                          ),
                        ),
                        PrioritySelector(
                          value: _priority,
                          showLabel: false,
                          alignment: WrapAlignment.center,
                          onChanged: (TaskPriority value) =>
                              setState(() => _priority = value),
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
            ),
          ),
        SliverToBoxAdapter(
          child: SectionHeader(
            title: 'Mes tâches',
            subtitle: 'Appui long : modifier · Double appui : terminer · Glisser : supprimer',
            action: widget.onOpenAssistant == null
                ? null
                : TextButton.icon(
                    onPressed: widget.onOpenAssistant,
                    icon: const Icon(Icons.auto_awesome, size: 18),
                    label: const Text('Demander à l’IA'),
                  ),
          ),
        ),
        if (tasks.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.task_alt,
              title: 'Aucune tâche pour le moment',
              message: 'Ajoutez votre première tâche avec le formulaire ci-dessus pour organiser vos révisions.',
              action: OutlinedButton.icon(
                onPressed: _titleFocus.requestFocus,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter une tâche'),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            sliver: SliverList.builder(
              itemCount: tasks.length,
              itemBuilder: (BuildContext context, int index) {
                final StudyTask task = tasks[index];
                return TaskTile(
                  key: ValueKey<String>(task.id),
                  task: task,
                  isDone: task.isDoneFor(userId),
                  canToggle: PermissionService.canToggleTask(user, task),
                  canEdit: PermissionService.canEditTask(user, task),
                  canDelete: PermissionService.canDeleteTask(user, task),
                  onToggle: (bool value) => _toggleTask(task, value),
                  onEdit: () => _editTask(task),
                  onDelete: () => _deleteTask(task),
                );
              },
            ),
          ),
      ],
    );
  }
}
