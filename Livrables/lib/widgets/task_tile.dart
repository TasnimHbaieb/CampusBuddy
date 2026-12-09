import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Tuile de planning : checkbox, double appui et balayage pour supprimer.
///
/// Les autorisations sont calculées en amont par `PermissionService` et
/// transmises sous forme de booléens : la tuile ne teste jamais le rôle.
class TaskTile extends StatefulWidget {
  const TaskTile({
    required this.task,
    required this.isDone,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    this.canToggle = true,
    this.canEdit = true,
    this.canDelete = true,
    super.key,
  });

  final StudyTask task;
  final bool isDone;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool canToggle;
  final bool canEdit;
  final bool canDelete;

  @override
  State<TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends State<TaskTile> {
  double _offset = 0;

  Color _priorityColor(ThemeData theme) {
    final Color base = switch (widget.task.priority) {
      TaskPriority.low => Colors.green,
      TaskPriority.medium => Colors.orange,
      TaskPriority.urgent => Colors.red,
    };
    return theme.brightness == Brightness.dark
        ? Color.lerp(base, Colors.white, 0.35)!
        : base;
  }

  void _finishDrag(DragEndDetails details) {
    if (!widget.canDelete) {
      setState(() => _offset = 0);
      return;
    }
    final double? velocity = details.primaryVelocity;
    if (_offset < -72 || (velocity != null && velocity < -220)) {
      HapticFeedback.mediumImpact();
      widget.onDelete();
    } else {
      setState(() => _offset = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final StudyTask task = widget.task;
    final bool isDone = widget.isDone;

    return GestureDetector(
      onHorizontalDragUpdate: (DragUpdateDetails details) {
        if (!widget.canDelete) return;
        setState(
          () => _offset = (_offset + details.delta.dx).clamp(-140.0, 0.0),
        );
      },
      onHorizontalDragEnd: _finishDrag,
      onDoubleTap: widget.canToggle ? () => widget.onToggle(!isDone) : null,
      onLongPress: widget.canEdit ? widget.onEdit : null,
      child: Stack(
        children: <Widget>[
          if (widget.canDelete)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                child: const Icon(Icons.delete_outline, color: Colors.red),
              ),
            ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            transform: Matrix4.translationValues(_offset, 0, 0),
            child: Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: <Widget>[
                    Checkbox(
                      value: isDone,
                      onChanged: widget.canToggle
                          ? (bool? value) => widget.onToggle(value ?? false)
                          : null,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            task.title,
                            maxLines: 2,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              decoration: isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: isDone ? theme.colorScheme.outline : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${task.course} · ${formatDueDate(task.due)}',
                            style: theme.textTheme.bodySmall,
                          ),
                          if (task.description.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                task.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          if (task.isPublished)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Wrap(
                                spacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  _badge(
                                    theme,
                                    icon: task.groupId == null
                                        ? Icons.school_outlined
                                        : Icons.groups_outlined,
                                    label:
                                        task.groupLabel ??
                                        task.classLabel ??
                                        'Classe',
                                    color: theme.colorScheme.primary,
                                  ),
                                  _badge(
                                    theme,
                                    icon: Icons.campaign_outlined,
                                    label: 'Publié par l’enseignant',
                                    color: theme.colorScheme.tertiary,
                                  ),
                                ],
                              ),
                            ),
                          if (task.isAiPlanned)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.auto_awesome,
                                    size: 12,
                                    color: theme.colorScheme.tertiary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Créneau proposé par l’IA',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.tertiary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _priorityColor(theme),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      task.priority.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: _priorityColor(theme),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (widget.canEdit)
                      IconButton(
                        tooltip: 'Modifier la tâche',
                        onPressed: widget.onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 19),
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: 40,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(
    ThemeData theme, {
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
