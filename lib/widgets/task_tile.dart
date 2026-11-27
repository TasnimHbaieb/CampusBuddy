import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Tuile de planning : checkbox, double appui et balayage pour supprimer.
class TaskTile extends StatefulWidget {
  const TaskTile({
    required this.task,
    required this.onToggle,
    required this.onDelete,
    super.key,
  });

  final StudyTask task;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  State<TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends State<TaskTile> {
  double _offset = 0;

  Color get _priorityColor => switch (widget.task.priority) {
    TaskPriority.low => Colors.green,
    TaskPriority.medium => Colors.orange,
    TaskPriority.urgent => Colors.red,
  };

  void _finishDrag(DragEndDetails details) {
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

    return GestureDetector(
      onHorizontalDragUpdate: (DragUpdateDetails details) {
        setState(
          () => _offset = (_offset + details.delta.dx).clamp(-140.0, 0.0),
        );
      },
      onHorizontalDragEnd: _finishDrag,
      onDoubleTap: () => widget.onToggle(!task.isDone),
      onLongPress: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${task.title} · ${task.course}'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      },
      child: Stack(
        children: <Widget>[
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
                      value: task.isDone,
                      onChanged: (bool? value) =>
                          widget.onToggle(value ?? false),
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
                              decoration: task.isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: task.isDone
                                  ? theme.colorScheme.outline
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${task.course} · ${formatDueDate(task.due)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _priorityColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      task.priority.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: _priorityColor,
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
}
