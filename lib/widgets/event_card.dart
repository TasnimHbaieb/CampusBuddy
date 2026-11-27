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
    super.key,
  });

  final CampusEvent event;
  final VoidCallback onOpen;
  final VoidCallback onToggleFavorite;

  @override
  State<EventCard> createState() => _EventCardState();
}

class _EventCardState extends State<EventCard> {
  Timer? _tapDelay;
  Timer? _heartTimer;
  bool _showHeart = false;

  @override
  void dispose() {
    _tapDelay?.cancel();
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

  void _handleTap() {
    // On retarde légèrement l'ouverture pour distinguer appui simple et double appui.
    _tapDelay?.cancel();
    _tapDelay = Timer(const Duration(milliseconds: 220), () {
      if (mounted) widget.onOpen();
    });
  }

  void _handleDoubleTap() {
    _tapDelay?.cancel();
    _burstHeart();
    widget.onToggleFavorite();
  }

  void _handleLongPress() {
    _tapDelay?.cancel();
    _burstHeart();
    widget.onToggleFavorite();
  }

  void _handleSwipe(DragEndDetails details) {
    final double? velocity = details.primaryVelocity;
    if (velocity != null && velocity.abs() > 160) {
      _burstHeart();
      widget.onToggleFavorite();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CampusEvent event = widget.event;

    return GestureDetector(
      onHorizontalDragEnd: _handleSwipe,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: 132,
          child: Stack(
            children: <Widget>[
              InkWell(
                onTap: _handleTap,
                onDoubleTap: _handleDoubleTap,
                onLongPress: _handleLongPress,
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
              Positioned(
                right: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    event.isFavorite ? Icons.favorite : Icons.favorite_border,
                    size: 18,
                    color: event.isFavorite
                        ? Colors.red
                        : theme.colorScheme.outline,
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
