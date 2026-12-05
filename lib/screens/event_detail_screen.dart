import 'dart:async';

import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/services/platform_services.dart';
import 'package:campus_buddy/theme/app_theme.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:campus_buddy/widgets/app_snack_bar.dart';
import 'package:campus_buddy/widgets/category_chip.dart';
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
    final String url = widget.event.url ?? 'https://www.univ.fr/';
    final bool ok = await PlatformServices.openUrl(url);
    if (!mounted) return;
    PlatformServices.showResultSnackBar(
      context,
      'Site de l’événement ouvert.',
      'Lien indisponible.',
      ok,
    );
  }

  Future<void> _openMap() async {
    final bool ok = await PlatformServices.openMap(widget.event.location);
    if (!mounted) return;
    PlatformServices.showResultSnackBar(
      context,
      'Itinéraire ouvert dans la carte.',
      'Carte indisponible.',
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
                    child: Image.asset(
                      event.imageAsset,
                      width: double.infinity,
                      height: 240,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 14,
                    left: 14,
                    child: CircleAvatar(
                      backgroundColor: theme.colorScheme.surface.withValues(
                        alpha: 0.92,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back),
                        tooltip: 'Retour à l’accueil',
                        onPressed: _goBack,
                      ),
                    ),
                  ),
                  if (widget.canFavorite)
                    Positioned(
                      top: 14,
                      right: 14,
                      child: CircleAvatar(
                        backgroundColor: theme.colorScheme.surface.withValues(
                          alpha: 0.92,
                        ),
                        child: IconButton(
                          icon: Icon(
                            _isFavorite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: _isFavorite ? Colors.red : null,
                          ),
                          tooltip: 'Ajouter aux favoris',
                          onPressed: _toggleFavorite,
                        ),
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
                              color: Colors.red.withValues(alpha: 0.85),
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
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        CategoryChip(category: event.category),
                        const SizedBox(height: 12),
                        Text(
                          event.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _infoRow(
                          Icons.event,
                          formatLongDate(event.start),
                          theme,
                        ),
                        const SizedBox(height: 10),
                        _infoRow(Icons.place_outlined, event.location, theme),
                        const SizedBox(height: 18),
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
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          children: event.tags
                              .map(
                                (String tag) => Chip(
                                  label: Text(tag),
                                  visualDensity: VisualDensity.compact,
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 20),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppTheme.radius),
                          child: Stack(
                            children: <Widget>[
                              Image.asset(
                                'assets/images/campus_map.png',
                                width: double.infinity,
                                height: 140,
                                fit: BoxFit.cover,
                              ),
                              Positioned(
                                left: 12,
                                bottom: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface.withValues(
                                      alpha: 0.9,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    event.location,
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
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
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 10),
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
