import 'package:flutter/material.dart';

/// Catégories des événements proposés sur le campus.
enum EventCategory { study, sport, culture, social }

/// Informations d'affichage associées à chaque catégorie.
extension EventCategoryUi on EventCategory {
  String get label => switch (this) {
    EventCategory.study => 'Études',
    EventCategory.sport => 'Sport',
    EventCategory.culture => 'Culture',
    EventCategory.social => 'Social',
  };

  String get asset => switch (this) {
    EventCategory.study => 'assets/images/event_study.png',
    EventCategory.sport => 'assets/images/event_sport.png',
    EventCategory.culture => 'assets/images/event_culture.png',
    EventCategory.social => 'assets/images/event_social.png',
  };

  IconData get icon => switch (this) {
    EventCategory.study => Icons.school_outlined,
    EventCategory.sport => Icons.sports_soccer_outlined,
    EventCategory.culture => Icons.theater_comedy_outlined,
    EventCategory.social => Icons.people_outline,
  };

  Color get color => switch (this) {
    EventCategory.study => const Color(0xFF3E7BFA),
    EventCategory.sport => const Color(0xFFF97316),
    EventCategory.culture => const Color(0xFFE5488E),
    EventCategory.social => const Color(0xFF0FA37F),
  };
}
