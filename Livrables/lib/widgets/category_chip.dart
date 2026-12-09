import 'package:campus_buddy/models/event_category.dart';
import 'package:flutter/material.dart';

/// Pastille de catégorie, utilisée sur les cartes et dans le détail.
class CategoryChip extends StatelessWidget {
  const CategoryChip({required this.category, this.compact = false, super.key});

  final EventCategory category;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    // En thème sombre, les couleurs saturées manquent de contraste sur le
    // fond de carte : on les éclaircit tout en gardant l'identité visuelle.
    final Color color = dark
        ? Color.lerp(category.color, Colors.white, 0.42)!
        : category.color;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? 0.18 : 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(category.icon, size: compact ? 13 : 15, color: color),
          SizedBox(width: compact ? 4 : 6),
          Text(
            category.label,
            style: TextStyle(
              color: color,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
