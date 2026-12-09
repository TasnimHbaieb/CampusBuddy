import 'dart:async';

import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/services/platform_services.dart';
import 'package:campus_buddy/theme/app_theme.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:campus_buddy/widgets/app_snack_bar.dart';
import 'package:campus_buddy/widgets/category_chip.dart';
import 'package:campus_buddy/widgets/event_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Détail d'un événement. Reçoit le modèle complexe via son constructeur et
/// retourne une copie mise à jour lors du retour (Navigator.pop).
class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({
    required this.event,
    this.canFavorite = false,
    super.key,
  });

  final CampusEvent event;

  /// Calculé par la couche de navigation à partir de [PermissionService].
  final bool canFavorite;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late bool _isFavorite;
  bool _showHeart = false;
  Timer? _heartTimer;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.event.isFavorite;
  }

  @override
  void dispose() {
    _heartTimer?.cancel();
    super.dispose();
  }

  CampusEvent get _updatedEvent =>
      widget.event.copyWith(isFavorite: _isFavorite);

  void _goBack() => Navigator.of(context).pop(_updatedEvent);

  void _toggleFavorite() {
    if (!widget.canFavorite) return;
    HapticFeedback.lightImpact();
    setState(() {
      _isFavorite = !_isFavorite;
      _showHeart = true;
    });
    _heartTimer?.cancel();
    _heartTimer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _showHeart = false);
    });
  }

  Future<void> _openSite() async {
    final String? url = widget.event.url;
    if (url == null || url.trim().isEmpty) {
      showAppSnackBar(context, 'Aucun site n’est associé à cet événement.');
      return;
    }
    final bool ok = await PlatformServices.openUrl(url);
    if (!mounted) return;
    PlatformServices.showResultSnackBar(
      context,
      'Site de l’événement ouvert dans le navigateur.',
      'Lien indisponible : vérifiez votre connexion.',
      ok,
    );
  }

  Future<void> _openMap() async {
    final bool ok = await PlatformServices.openMap(widget.event.location);
    if (!mounted) return;
    PlatformServices.showResultSnackBar(
      context,
      'Itinéraire ouvert dans la carte.',
      'Itinéraire indisponible.',
      ok,
    );
  }

  Future<void> _share() async {
    final String text =
        '${widget.event.title}\n'
        '${formatLongDate(widget.event.start)} · ${widget.event.location}\n'
        '${widget.event.description}';
    final bool ok = await PlatformServices.share(
      text,
      subject: 'Événement CampusBuddy',
    );
    if (!mounted) return;
    PlatformServices.showResultSnackBar(
      context,
      'Événement partagé.',
      'Partage annulé.',
      ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CampusEvent event = widget.event;

    return PopScope<CampusEvent>(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, CampusEvent? result) {
        if (!didPop) _goBack();
      },
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Stack(
                children: <Widget>[
                  GestureDetector(
                    onDoubleTap: widget.canFavorite ? _toggleFavorite : null,
                    onLongPress: widget.canFavorite
                        ? () => showAppSnackBar(
                            context,
                            'Appui long : double appui pour ajouter aux favoris',
                          )
                        : null,
                    child: Hero(
                      tag: 'event-image-${event.id}',
                      child: EventImage(
                        event: event,
                        width: double.infinity,
                        height: 264,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              const Color(0x8A000000),
                              const Color(0x00000000),
                              theme.colorScheme.surface,
                            ],
                            stops: const <double>[0, 0.5, 1],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    left: 14,
                    child: _RoundAction(
                      tooltip: 'Retour à l’accueil',
                      icon: Icons.arrow_back,
                      onPressed: _goBack,
                    ),
                  ),
                  if (widget.canFavorite)
                    Positioned(
                      top: 14,
                      right: 14,
                      child: _RoundAction(
                        tooltip: _isFavorite
                            ? 'Retirer des favoris'
                            : 'Ajouter aux favoris',
                        icon: _isFavorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: _isFavorite ? theme.colorScheme.secondary : null,
                        onPressed: _toggleFavorite,
                      ),
                    ),
                  if (widget.canFavorite)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: _showHeart ? 1 : 0,
                          duration: const Duration(milliseconds: 160),
                          child: Center(
                            child: Icon(
                              Icons.favorite,
                              size: 90,
                              color: theme.colorScheme.secondary.withValues(
                                alpha: 0.85,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        CategoryChip(category: event.category),
                        const SizedBox(height: 12),
                        Text(
                          event.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant
                                  .withValues(alpha: 0.6),
                            ),
                          ),
                          child: Column(
                            children: <Widget>[
                              _infoRow(
                                Icons.event,
                                formatLongDate(event.start),
                                theme,
                              ),
                              Divider(
                                height: 22,
                                color: theme.colorScheme.outlineVariant
                                    .withValues(alpha: 0.5),
                              ),
                              _infoRow(
                                Icons.place_outlined,
                                event.location,
                                theme,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'À propos',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          event.description,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.55,
                          ),
                        ),
                        if (event.tags.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: event.tags
                                .map(
                                  (String tag) => Chip(
                                    label: Text(tag),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                        const SizedBox(height: 20),
                        Material(
                          clipBehavior: Clip.antiAlias,
                          borderRadius: BorderRadius.circular(AppTheme.radius),
                          child: InkWell(
                            onTap: _openMap,
                            child: SizedBox(
                              height: 168,
                              child: Stack(
                                fit: StackFit.expand,
                                children: <Widget>[
                                  Image.asset(
                                    'assets/images/campus_map.png',
                                    fit: BoxFit.cover,
                                    filterQuality: FilterQuality.high,
                                  ),
                                  const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: <Color>[
                                          Color(0x000B2A2D),
                                          Color(0xD90B2A2D),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 14,
                                    right: 14,
                                    bottom: 14,
                                    child: Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: Text(
                                            event.location,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelLarge
                                                ?.copyWith(color: Colors.white),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              Icon(
                                                Icons.directions,
                                                size: 16,
                                                color:
                                                    theme.colorScheme.primary,
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                'Itinéraire',
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color: theme
                                                          .colorScheme
                                                          .primary,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _openSite,
                            icon: const Icon(Icons.open_in_new),
                            label: const Text('Ouvrir le site de l’événement'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _openMap,
                                icon: const Icon(Icons.directions),
                                label: const Text('Itinéraire'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextButton.icon(
                                onPressed: _share,
                                icon: const Icon(Icons.share),
                                label: const Text('Partager'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Center(
                          child: TextButton.icon(
                            onPressed: _goBack,
                            icon: const Icon(Icons.arrow_back),
                            label: const Text('Retour à l’accueil'),
                          ),
                        ),
                      ],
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

  Widget _infoRow(IconData icon, String text, ThemeData theme) {
    return Row(
      children: <Widget>[
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            size: 19,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Bouton circulaire translucide posé sur l'image d'en-tête.
class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.color,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface.withValues(alpha: 0.94),
      elevation: 2,
      shadowColor: theme.colorScheme.shadow.withValues(alpha: 0.2),
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(icon, color: color),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }
}
