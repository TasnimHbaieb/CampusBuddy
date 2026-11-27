import 'package:flutter/material.dart';

/// Profil étudiant éditable depuis l'écran « Mon profil ».
class StudentProfile {
  const StudentProfile({
    required this.name,
    required this.email,
    required this.level,
    required this.interests,
    required this.avatarAsset,
  });

  final String name;
  final String email;
  final String level;
  final List<String> interests;
  final String avatarAsset;

  static const List<String> levels = <String>[
    'Licence 1',
    'Licence 2',
    'Licence 3',
    'Master 1',
    'Master 2',
  ];

  static const List<String> availableInterests = <String>[
    'Événements',
    'Sport',
    'Lectures',
    'Projets',
  ];

  StudentProfile copyWith({
    String? name,
    String? email,
    String? level,
    List<String>? interests,
    String? avatarAsset,
  }) {
    return StudentProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      level: level ?? this.level,
      interests: interests ?? this.interests,
      avatarAsset: avatarAsset ?? this.avatarAsset,
    );
  }
}

/// Raccourci affiché dans la grille de l'accueil.
class QuickAction {
  const QuickAction({
    required this.label,
    required this.icon,
    required this.url,
  });

  final String label;
  final String url;
  final IconData icon;
}
