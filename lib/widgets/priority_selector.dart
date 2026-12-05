import 'package:campus_buddy/models/study_task.dart';
import 'package:flutter/material.dart';

/// Sélecteur de priorité partagé par les formulaires de tâche.
class PrioritySelector extends StatelessWidget {
  const PrioritySelector({
    required this.value,
    required this.onChanged,
    this.showLabel = true,
    this.alignment = WrapAlignment.start,
    super.key,
  });

  final TaskPriority value;
  final ValueChanged<TaskPriority> onChanged;
  final bool showLabel;
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (showLabel) Text('Priorité', style: theme.textTheme.labelLarge),
        RadioGroup<TaskPriority>(
          groupValue: value,
          onChanged: (TaskPriority? next) {
            if (next != null) onChanged(next);
          },
          child: Wrap(
            alignment: alignment,
            children: <Widget>[
              for (final TaskPriority priority in TaskPriority.values)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Radio<TaskPriority>(value: priority),
                    Text(priority.label, style: theme.textTheme.labelLarge),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
