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
  /// Identité de l'établissement de démonstration : l'École Supérieure de
  /// Commerce de Sfax, rattachée à l'Université de Sfax.
  static const String campusName = 'École Supérieure de Commerce de Sfax';
  static const String campusShortName = 'ESC Sfax';
  static const String universityName = 'Université de Sfax';

  /// Liens institutionnels et services réellement accessibles.
  ///
  /// Tous ces sites répondent en HTTPS : un appui depuis l'accueil, le profil
  /// ou le détail d'un événement ouvre donc toujours une page existante.
  static const String campusSite = 'https://escs.rnu.tn/fr';
  static const String universitySite = 'https://uss.rnu.tn/';
  static const String librarySite =
      'https://escs.rnu.tn/fr/esc-sfax/services-aux-etudiants/bibliotheque';
  static const String scolaritySite =
      'https://escs.rnu.tn/fr/esc-sfax/services-aux-etudiants/scolarite';
  static const String internshipSite =
      'https://escs.rnu.tn/fr/espace-entreprise/offres-d-emploi-et-de-stages';
  static const String studentLifeSite =
      'https://escs.rnu.tn/fr/vie-universitaire/clubs-et-associations';
  static const String cultureSite =
      'https://escs.rnu.tn/fr/actualites/manifestations/manifestations-culturelles';
  static const String sportSite =
      'https://escs.rnu.tn/fr/actualites/manifestations/manifestations-sportives';
  static const String scienceSite =
      'https://escs.rnu.tn/fr/actualites/manifestations/manifestations-scientifiques';

  /// Mot de passe commun aux trois comptes de démonstration. Ces comptes sont
  /// fictifs : aucune authentification réelle n'est effectuée.
  static const String demoPassword = 'campus2026';

  static const List<UserAccount> accounts = <UserAccount>[
    UserAccount(
      id: 'user-admin',
      name: 'Tasnim Hbaieb',
      email: 'tasnim.hbaieb@escs.rnu.tn',
      password: demoPassword,
      role: UserRole.admin,
    ),
    UserAccount(
      id: 'user-teacher',
      name: 'Sirine Jmal',
      email: 'sirine.jmal@escs.rnu.tn',
      password: demoPassword,
      role: UserRole.teacher,
      group: 'Groupe A',
      classIds: <String>['class-l3', 'class-m1'],
      classNames: <String>['Licence 3', 'Master 1'],
    ),
    UserAccount(
      id: 'user-student',
      name: 'Chaima Abessi',
      email: 'chaima.abessi@etudiant.escs.rnu.tn',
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
      email: 'nora.diallo@etudiant.escs.rnu.tn',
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
      description:
          'Troisième année de licence en sciences de gestion (ESC Sfax).',
    ),
    SchoolClass(
      id: 'class-m1',
      name: 'Master 1',
      description: 'Première année de master en finance (ESC Sfax).',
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
      title: 'Atelier : business plan & étude de marché',
      description:
          'Construisez un business plan complet et apprenez à analyser un '
          'marché local. Atelier pratique animé par le club Entreprendre de '
          'l’ESC Sfax.',
      category: EventCategory.study,
      start: DateTime(2026, 12, 3, 9, 30),
      location: 'ESC Sfax · Salle informatique 2',
      imageAsset: 'assets/images/event_study.png',
      url: 'https://escs.rnu.tn/fr/formation/licences/sciences-de-gestion/management',
      tags: <String>['Business plan', 'Marketing', 'Atelier'],
      isFavorite: true,
    ),
    CampusEvent(
      id: 'evt-2',
      title: 'Tournoi de football inter-filières',
      description:
          'Inscription libre, équipes de 5. Matchs sur le terrain synthétique '
          'du complexe sportif universitaire de Sfax.',
      category: EventCategory.sport,
      start: DateTime(2026, 12, 4, 14, 0),
      location: 'Complexe sportif universitaire · Terrain 2',
      imageAsset: 'assets/images/event_sport.png',
      url: sportSite,
      tags: <String>['Football', 'Compétition'],
    ),
    CampusEvent(
      id: 'evt-3',
      title: 'Journées culturelles de l’ESC Sfax',
      description:
          'Spectacles, expositions et stands gastronomiques organisés par les '
          'clubs étudiants de l’École Supérieure de Commerce de Sfax.',
      category: EventCategory.culture,
      start: DateTime(2026, 12, 5, 17, 0),
      location: 'Cour de l’ESC Sfax · Amphithéâtre',
      imageAsset: 'assets/images/event_culture.png',
      url: cultureSite,
      tags: <String>['Musique', 'Exposition'],
    ),
    CampusEvent(
      id: 'evt-4',
      title: 'Petit-déjeuner des étudiantes',
      description:
          'Un moment convivial pour rencontrer les nouvelles étudiantes et '
          'découvrir les clubs et associations de l’ESC Sfax.',
      category: EventCategory.social,
      start: DateTime(2026, 12, 8, 8, 45),
      location: 'Cafétéria de l’ESC Sfax',
      imageAsset: 'assets/images/event_social.png',
      url: studentLifeSite,
      tags: <String>['Rencontre', 'Associations'],
    ),
    CampusEvent(
      id: 'evt-5',
      title: 'Conférence : finance digitale et intelligence artificielle',
      description:
          'Un enseignant-chercheur de l’Université de Sfax présente les usages '
          'de l’IA dans la finance et les enjeux éthiques associés.',
      category: EventCategory.study,
      start: DateTime(2026, 12, 10, 10, 0),
      location: 'Amphithéâtre A · ESC Sfax',
      imageAsset: 'assets/images/event_study.png',
      url: scienceSite,
      tags: <String>['IA', 'Finance', 'Conférence'],
    ),
    CampusEvent(
      id: 'evt-6',
      title: 'Session yoga du soir',
      description:
          'Une séance relaxante pour relâcher la pression des examens. Tapis '
          'fournis sur place, ouverte à tous les niveaux.',
      category: EventCategory.sport,
      start: DateTime(2026, 12, 12, 18, 30),
      location: 'Salle omnisports · Université de Sfax',
      imageAsset: 'assets/images/event_sport.png',
      url: sportSite,
      tags: <String>['Yoga', 'Bien-être'],
    ),
  ];

  static final List<StudyTask> tasks = <StudyTask>[
    StudyTask(
      id: 'task-1',
      title: 'Rendre le rapport d’analyse financière',
      course: 'Finance',
      due: DateTime(2026, 12, 4, 23, 59),
      priority: TaskPriority.urgent,
      ownerId: 'user-student',
      classId: 'class-l3',
      groupId: 'group-a',
    ),
    StudyTask(
      id: 'task-2',
      title: 'Réviser les chapitres 4 à 6',
      course: 'Comptabilité générale',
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
      course: 'Marketing',
      due: DateTime(2026, 12, 8, 12, 0),
      priority: TaskPriority.medium,
      ownerId: 'user-student',
      classId: 'class-l3',
      groupId: 'group-a',
    ),
    StudyTask(
      id: 'task-4',
      title: 'Emprunter les ouvrages de la bibliothèque',
      course: 'Méthodologie de recherche',
      due: DateTime(2026, 12, 15, 10, 0),
      priority: TaskPriority.low,
      ownerId: 'user-student',
      classId: 'class-l3',
      groupId: 'group-a',
    ),
    StudyTask(
      id: 'task-teacher-1',
      title: 'Rapport de stage – version finale',
      course: 'Gestion de projet',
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
      label: 'ESC Sfax',
      icon: Icons.school_outlined,
      url: campusSite,
    ),
    QuickAction(
      label: 'Bibliothèque',
      icon: Icons.local_library_outlined,
      url: librarySite,
    ),
    QuickAction(
      label: 'Scolarité',
      icon: Icons.badge_outlined,
      url: scolaritySite,
    ),
    QuickAction(
      label: 'Stages & emploi',
      icon: Icons.work_outline,
      url: internshipSite,
    ),
  ];

  static const StudentProfile initialProfile = StudentProfile(
    name: 'Chaima Abessi',
    email: 'chaima.abessi@etudiant.escs.rnu.tn',
    level: 'Licence 3',
    interests: <String>['Événements', 'Projets'],
    avatarAsset: 'assets/images/avatar.png',
  );
}
