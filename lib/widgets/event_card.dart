import 'dart:async';

import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:campus_buddy/widgets/category_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Carte d'événement riche en gestes : appui, double appui, appui long et balayage.
class EventCard extends StatefulWidget {
  const EventCard({
    required this.event,
    required this.onOpen,
    required this.onToggleFavorite,
    this.canFavorite = true,
    super.key,
  });

  final CampusEvent event;
  final VoidCallback onOpen;
  final VoidCallback onToggleFavorite;
  final bool canFavorite;

  @override
  State<EventCard> createState() => _EventCardState();
}

class _EventCardState extends State<EventCard> {
  Timer? _heartTimer;
  bool _showHeart = false;

  @override
  void dispose() {
    _heartTimer?.cancel();
    super.dispose();
  }

  void _burstHeart() {
    HapticFeedback.lightImpact();
    setState(() => _showHeart = true);
    _heartTimer?.cancel();
    _heartTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _showHeart = false);
    });
  }

  void _toggleFavorite() {
    _burstHeart();
    widget.onToggleFavorite();
  }

  void _handleSwipe(DragEndDetails details) {
    final double? velocity = details.primaryVelocity;
    if (velocity != null && velocity.abs() > 160) _toggleFavorite();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CampusEvent event = widget.event;

    return GestureDetector(
      onHorizontalDragEnd: widget.canFavorite ? _handleSwipe : null,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: 148,
          child: Stack(
            children: <Widget>[
              InkWell(
                onTap: widget.onOpen,
                onDoubleTap: widget.canFavorite ? _toggleFavorite : null,
                onLongPress: widget.canFavorite ? _toggleFavorite : null,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SizedBox(
                      width: 108,
                      child: Image.asset(event.imageAsset, fit: BoxFit.cover),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            CategoryChip(
                              category: event.category,
                              compact: true,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              event.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.schedule,
                                  size: 14,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    formatShortDate(event.start),
                                    style: theme.textTheme.bodySmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.place_outlined,
                                  size: 14,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    event.location,
                                    style: theme.textTheme.bodySmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.canFavorite)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Material(
                    color: theme.colorScheme.surface.withValues(alpha: 0.92),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: event.isFavorite
                          ? 'Retirer des favoris'
                          : 'Ajouter aux favoris',
                      onPressed: _toggleFavorite,
                      iconSize: 18,
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      icon: Icon(
                        event.isFavorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: event.isFavorite
                            ? Colors.red
                            : theme.colorScheme.outline,
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _showHeart ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Center(
                      child: Icon(
                        Icons.favorite,
                        size: 74,
                        color: Colors.red.withValues(alpha: 0.82),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
