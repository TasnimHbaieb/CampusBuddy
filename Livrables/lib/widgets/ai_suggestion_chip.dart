import 'package:flutter/material.dart';

/// Suggestion cliquable affichée sous un message de l'assistant.
class AiSuggestionChip extends StatelessWidget {
  const AiSuggestionChip({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ActionChip(
      avatar: Icon(
        Icons.north_east,
        size: 15,
        color: theme.colorScheme.primary,
      ),
      label: Text(label),
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      side: BorderSide(
        color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
      ),
    );
  }
}
