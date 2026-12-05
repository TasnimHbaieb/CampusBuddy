import 'dart:math' as math;

import 'package:campus_buddy/models/ai_message.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:campus_buddy/widgets/ai_suggestion_chip.dart';
import 'package:campus_buddy/widgets/category_chip.dart';
import 'package:flutter/material.dart';

/// Bulle de conversation, résultats d'événements et proposition de planning.
class AiChatBubble extends StatelessWidget {
  const AiChatBubble({
    required this.message,
    this.onOpenEvent,
    this.onApplyPlan,
    this.onRetry,
    this.onSuggestionTap,
    super.key,
  });

  final AiMessage message;
  final ValueChanged<CampusEvent>? onOpenEvent;
  final ValueChanged<AiMessage>? onApplyPlan;
  final VoidCallback? onRetry;
  final ValueChanged<String>? onSuggestionTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool user = message.isUser;
    final Color background = user
        ? theme.colorScheme.primary
        : message.isError
        ? theme.colorScheme.errorContainer
        : theme.colorScheme.surfaceContainerLowest;
    final Color foreground = user
        ? theme.colorScheme.onPrimary
        : message.isError
        ? theme.colorScheme.onErrorContainer
        : theme.colorScheme.onSurface;
    final double maxWidth = math.min(
      560,
      MediaQuery.sizeOf(context).width * (user ? 0.78 : 0.9),
    );

    return Semantics(
      container: true,
      label: user ? 'Votre message' : 'Réponse de CampusBuddy AI',
      child: Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 2),
        child: Row(
          mainAxisAlignment: user
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (!user) ...<Widget>[
              _AssistantAvatar(theme: theme, isError: message.isError),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Column(
                crossAxisAlignment: user
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: <Widget>[
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: background,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(user ? 18 : 5),
                          bottomRight: Radius.circular(user ? 5 : 18),
                        ),
                        border: user || message.isError
                            ? null
                            : Border.all(
                                color: theme.colorScheme.outlineVariant
                                    .withValues(alpha: 0.45),
                              ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (message.text.trim().isNotEmpty)
                              Text(
                                message.text,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: foreground,
                                  height: 1.42,
                                ),
                              ),
                            if (message.events.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 10),
                              for (final CampusEvent event in message.events)
                                _EventResult(
                                  event: event,
                                  onOpen: onOpenEvent == null
                                      ? null
                                      : () => onOpenEvent!(event),
                                ),
                            ],
                            if (message.plan != null) ...<Widget>[
                              const SizedBox(height: 12),
                              _PlanCard(
                                plan: message.plan!,
                                applied: message.planApplied,
                                onApply: onApplyPlan == null
                                    ? null
                                    : () => onApplyPlan!(message),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (message.suggestions.isNotEmpty &&
                      onSuggestionTap != null) ...<Widget>[
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth + 60),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: message.suggestions
                            .map(
                              (String suggestion) => AiSuggestionChip(
                                label: suggestion,
                                onTap: () => onSuggestionTap!(suggestion),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                  if (message.isError && onRetry != null) ...<Widget>[
                    const SizedBox(height: 4),
                    TextButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Réessayer'),
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(top: 3, left: 3, right: 3),
                    child: Text(
                      _time(message.createdAt),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (user) ...<Widget>[
              const SizedBox(width: 8),
              CircleAvatar(
                radius: 16,
                backgroundColor: theme.colorScheme.secondaryContainer,
                child: Icon(
                  Icons.person_outline,
                  size: 18,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _time(DateTime date) {
    final String hour = date.hour.toString().padLeft(2, '0');
    final String minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _AssistantAvatar extends StatelessWidget {
  const _AssistantAvatar({required this.theme, required this.isError});

  final ThemeData theme;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 16,
      backgroundColor: isError
          ? theme.colorScheme.errorContainer
          : theme.colorScheme.primaryContainer,
      child: Icon(
        isError ? Icons.error_outline : Icons.auto_awesome,
        size: 18,
        color: isError
            ? theme.colorScheme.onErrorContainer
            : theme.colorScheme.onPrimaryContainer,
      ),
    );
  }
}

class _EventResult extends StatelessWidget {
  const _EventResult({required this.event, this.onOpen});

  final CampusEvent event;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: Key('ai-event-${event.id}'),
          onTap: onOpen,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: Image.asset(
                    event.imageAsset,
                    width: 52,
                    height: 52,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        formatShortDate(event.start),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        event.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                CategoryChip(category: event.category, compact: true),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.applied,
    required this.onApply,
  });

  final AiPlan plan;
  final bool applied;
  final VoidCallback? onApply;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.tertiary.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.event_available,
                size: 18,
                color: theme.colorScheme.tertiary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Proposition de planning',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            plan.summary,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          for (final MapEntry<int, AiPlanItem> entry
              in plan.items.asMap().entries) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.tertiary.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${entry.key + 1}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.tertiary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          entry.value.task.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${formatShortDate(entry.value.slot)} · '
                          '${entry.value.reason}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 2),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: applied ? null : onApply,
              icon: Icon(
                applied ? Icons.check_circle_outline : Icons.playlist_add,
                size: 19,
              ),
              label: Text(
                applied ? 'Créneaux ajoutés' : 'Ajouter ces créneaux',
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Les tâches d’origine sont conservées. Vous pourrez modifier ou '
            'supprimer les créneaux depuis le planning.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
