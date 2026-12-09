import 'dart:typed_data';

import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_category.dart';
import 'package:flutter/material.dart';

/// Illustration d'un événement : image importée par l'administration quand il
/// y en a une, sinon l'illustration de la catégorie (image par défaut).
///
/// En cas d'image importée illisible (fichier corrompu), le rendu retombe
/// automatiquement sur l'image par défaut de la catégorie pour ne jamais
/// laisser un cadre vide.
class EventImage extends StatelessWidget {
  const EventImage({
    required this.event,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.filterQuality = FilterQuality.medium,
    super.key,
  });

  final CampusEvent event;
  final BoxFit fit;
  final double? width;
  final double? height;
  final FilterQuality filterQuality;

  @override
  Widget build(BuildContext context) {
    Widget fallback() => Image(
      image: AssetImage(event.category.asset),
      fit: fit,
      width: width,
      height: height,
      filterQuality: filterQuality,
    );

    final Uint8List? bytes = event.imageBytes;
    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(
        bytes,
        fit: fit,
        width: width,
        height: height,
        filterQuality: filterQuality,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback(),
      );
    }
    return Image.asset(
      event.imageAsset,
      fit: fit,
      width: width,
      height: height,
      filterQuality: filterQuality,
      errorBuilder: (_, _, _) => fallback(),
    );
  }
}
