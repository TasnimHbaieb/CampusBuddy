import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_category.dart';
import 'package:campus_buddy/models/school_class.dart';
import 'package:campus_buddy/models/school_group.dart';
import 'package:campus_buddy/models/student_profile.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:flutter/material.dart';

/// Jeu de données local, volontairement déterministe pour les captures d'écran.
class MockData {
  static const String campusSite = 'https://www.univ.fr';

  /// Mot de passe commun aux trois comptes de démonstration. Ces comptes sont
  /// fictifs : aucune authentification réelle n'est effectuée.
  static const String demoPassword = 'campus2026';

  static const List<UserAccount> accounts = <UserAccount>[
    UserAccount(
      id: 'user-admin',
      name: 'Tasnim Hbaieb',
      email: 'tasnimhbaieb@campus.fr',
      password: demoPassword,
      role: UserRole.admin,
    ),
    UserAccount(
      id: 'user-teacher',
      name: 'Sirine Jmal',
      email: 'sirinejmal@campus.fr',
      password: demoPassword,
      role: UserRole.teacher,
      group: 'Groupe A',
      classIds: <String>['class-l3', 'class-m1'],
      classNames: <String>['Licence 3', 'Master 1'],
    ),
    UserAccount(
      id: 'user-student',
      name: 'Chaima Abessi',
      email: 'chaimaabessi@etudiant.univ.fr',
      password: demoPassword,
      role: UserRole.student,
      group: 'Groupe A',
      classId: 'class-l3',
      groupId: 'group-a',
      className: 'Licence 3',
    ),
    UserAccount(
      id: 'user-student-2',
      name: 'Nora Diallo',
      email: 'nora.diallo@etudiant.univ.fr',
      password: demoPassword,
      role: UserRole.student,
      group: 'Groupe B',
      classId: 'class-l3',
      groupId: 'group-b',
      className: 'Licence 3',
    ),
  ];

  /// Classes de démonstration, alignées sur les identifiants SQLite.
  static const List<SchoolClass> classes = <SchoolClass>[
    SchoolClass(
      id: 'class-l3',
      name: 'Licence 3',
      description: 'Troisième année de licence informatique.',
    ),
    SchoolClass(
      id: 'class-m1',
      name: 'Master 1',
      description: 'Première année de master informatique.',
    ),
  ];

  /// Groupes de démonstration, rattachés à une classe réelle.
  static const List<SchoolGroup> groups = <SchoolGroup>[
    SchoolGroup(id: 'group-a', name: 'Groupe A', classId: 'class-l3'),
    SchoolGroup(id: 'group-b', name: 'Groupe B', classId: 'class-l3'),
    SchoolGroup(id: 'group-m1', name: 'Groupe M1', classId: 'class-m1'),
  ];

  static final List<CampusEvent> events = <CampusEvent>[
    CampusEvent(
      id: 'evt-1',
      title: 'Atelier Flutter & Material 3',
      description:
          'Découvrez les bases de Flutter : widgets, état et navigation. '
          'Un atelier pratique encadré par les étudiants du club DevOps.',
      category: EventCategory.study,
      start: DateTime(2026, 12, 3, 9, 30),
      location: 'Bâtiment B · Salle B204',
      imageAsset: 'assets/images/event_study.png',
      url: 'https://flutter.dev/learn',
      tags: <String>['Flutter', 'Dart', 'Atelier'],
      isFavorite: true,
    ),
    CampusEvent(
      id: 'evt-2',
      title: 'Tournoi de football 5x5',
      description:
          'Inscription libre, équipes de 5. Matchs sur le terrain synthétique '
          'du complexe sportif universitaire.',
      category: EventCategory.sport,
      start: DateTime(2026, 12, 4, 14, 0),
      location: 'Complexe sportif · Terrain 2',
      imageAsset: 'assets/images/event_sport.png',
      url: 'https://www.ffe.com/',
      tags: <String>['Football', 'Compétition'],
    ),
    CampusEvent(
      id: 'evt-3',
      title: 'Festival des cultures',
      description:
          'Spectacles, expositions et stands gastronomiques organisés par les '
          'associations étudiantes internationales.',
      category: EventCategory.culture,
      start: DateTime(2026, 12, 5, 17, 0),
      location: 'Cour centrale · Amphithéâtre',
      imageAsset: 'assets/images/event_culture.png',
      url: campusSite,
      tags: <String>['Musique', 'Exposition'],
    ),
    CampusEvent(
      id: 'evt-4',
      title: 'Petit-déjeuner des étudiants',
      description:
          'Un moment convivial pour rencontrer les nouveaux étudiants et '
          'découvrir les clubs et associations du campus.',
      category: EventCategory.social,
      start: DateTime(2026, 12, 8, 8, 45),
      location: 'Cafétéria · Espace détente',
      imageAsset: 'assets/images/event_social.png',
      url: campusSite,
      tags: <String>['Rencontre', 'Associations'],
    ),
    CampusEvent(
      id: 'evt-5',
      title: 'Conférence : Intelligence artificielle',
      description:
          'Un chercheur présente les applications de l’IA dans la vie '
          'quotidienne et les enjeux éthiques associés.',
      category: EventCategory.study,
      start: DateTime(2026, 12, 10, 10, 0),
      location: 'Amphithéâtre A · Grand amph',
      imageAsset: 'assets/images/event_study.png',
      url: 'https://www.unesco.org/fr/artificial-intelligence',
      tags: <String>['IA', 'Conférence'],
    ),
    CampusEvent(
      id: 'evt-6',
      title: 'Session yoga du soir',
      description:
          'Une séance relaxante pour relâcher la pression des examens. Tapis fournis '
          'sur place, ouvert à tous les niveaux.',
      category: EventCategory.sport,
      start: DateTime(2026, 12, 12, 18, 30),
      location: 'Gymnase · Studio 1',
      imageAsset: 'assets/images/event_sport.png',
      tags: <String>['Yoga', 'Bien-être'],
    ),
  ];

  static final List<StudyTask> tasks = <StudyTask>[
    StudyTask(
      id: 'task-1',
      title: 'Rendre le mini-projet Flutter',
      course: 'Développement mobile',
      due: DateTime(2026, 12, 4, 23, 59),
      priority: TaskPriority.urgent,
      ownerId: 'user-student',
      classId: 'class-l3',
      groupId: 'group-a',
    ),
    StudyTask(
      id: 'task-2',
      title: 'Réviser les chapitres 4 à 6',
      course: 'Bases de données',
      due: DateTime(2026, 12, 6, 18, 0),
      priority: TaskPriority.medium,
      ownerId: 'user-student',
      classId: 'class-l3',
      groupId: 'group-a',
      isDone: true,
    ),
    StudyTask(
      id: 'task-3',
      title: 'Préparer la présentation orale',
      course: 'Génie logiciel',
      due: DateTime(2026, 12, 8, 12, 0),
      priority: TaskPriority.medium,
      ownerId: 'user-student',
      classId: 'class-l3',
      groupId: 'group-a',
    ),
    StudyTask(
      id: 'task-4',
      title: 'Emprunter les livres de la bibliothèque',
      course: 'Recherche',
      due: DateTime(2026, 12, 15, 10, 0),
      priority: TaskPriority.low,
      ownerId: 'user-student',
      classId: 'class-l3',
      groupId: 'group-a',
    ),
    StudyTask(
      id: 'task-teacher-1',
      title: 'Rapport de stage – version finale',
      course: 'Génie logiciel',
      description: 'Déposer le rapport PDF et la présentation associée.',
      due: DateTime(2026, 12, 9, 18, 0),
      priority: TaskPriority.urgent,
      ownerId: 'user-teacher',
      classId: 'class-l3',
      groupId: 'group-a',
      className: 'Licence 3',
      groupName: 'Groupe A',
      teacherName: 'Sirine Jmal',
      isPublished: true,
    ),
  ];

  static const List<QuickAction> quickActions = <QuickAction>[
    QuickAction(
      label: 'Site du campus',
      icon: Icons.school_outlined,
      url: campusSite,
    ),
    QuickAction(
      label: 'Bibliothèque',
      icon: Icons.local_library_outlined,
      url: 'https://www.univ.fr/bibliotheque',
    ),
    QuickAction(
      label: 'Cantine',
      icon: Icons.restaurant_outlined,
      url: 'https://www.univ.fr/restauration',
    ),
    QuickAction(
      label: 'Services',
      icon: Icons.support_agent_outlined,
      url: 'https://www.univ.fr/services',
    ),
  ];

  static const StudentProfile initialProfile = StudentProfile(
    name: 'Chaima Abessi',
    email: 'chaimaabessi@etudiant.univ.fr',
    level: 'Licence 3',
    interests: <String>['Événements', 'Projets'],
    avatarAsset: 'assets/images/avatar.png',
  );
}
