import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/services/permission_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const UserAccount admin = UserAccount(
    id: 'admin',
    name: 'Tasnim Hbaieb',
    email: 'tasnimhbaieb@campus.fr',
    password: 'campus2026',
    role: UserRole.admin,
  );
  const UserAccount teacher = UserAccount(
    id: 'teacher',
    name: 'Sirine Jmal',
    email: 'sirinejmal@campus.fr',
    password: 'campus2026',
    role: UserRole.teacher,
    group: 'Groupe A',
  );
  const UserAccount otherTeacher = UserAccount(
    id: 'teacher-2',
    name: 'Marc Petit',
    email: 'marc@campus.fr',
    password: 'campus2026',
    role: UserRole.teacher,
    group: 'Groupe B',
  );
  const UserAccount studentA = UserAccount(
    id: 'student-a',
    name: 'Chaima Abessi',
    email: 'chaimaabessi@etudiant.univ.fr',
    password: 'campus2026',
    role: UserRole.student,
    group: 'Groupe A',
  );
  const UserAccount studentB = UserAccount(
    id: 'student-b',
    name: 'Nora Diallo',
    email: 'nora@etudiant.univ.fr',
    password: 'campus2026',
    role: UserRole.student,
    group: 'Groupe B',
  );

  final DateTime due = DateTime(2026, 12, 9, 18);
  final StudyTask personalA = StudyTask(
    id: 'personal-a',
    title: 'Tâche personnelle de Chaima',
    course: 'Développement mobile',
    due: due,
    priority: TaskPriority.medium,
    ownerId: studentA.id,
  );
  final StudyTask personalB = StudyTask(
    id: 'personal-b',
    title: 'Tâche personnelle de Nora',
    course: 'Bases de données',
    due: due,
    priority: TaskPriority.low,
    ownerId: studentB.id,
  );
  final StudyTask publishedA = StudyTask(
    id: 'published-a',
    title: 'Publication de Sirine',
    course: 'Génie logiciel',
    due: due,
    priority: TaskPriority.urgent,
    ownerId: teacher.id,
    groupId: 'Groupe A',
    isPublished: true,
  );
  final StudyTask publishedB = StudyTask(
    id: 'published-b',
    title: 'Publication de Marc',
    course: 'Réseaux',
    due: due,
    priority: TaskPriority.medium,
    ownerId: otherTeacher.id,
    groupId: 'Groupe B',
    isPublished: true,
  );

  group('Administration', () {
    test('gère les événements et les comptes', () {
      expect(PermissionService.canManageEvents(admin), isTrue);
      expect(PermissionService.canManageAccounts(admin), isTrue);
      expect(PermissionService.canManageEvents(teacher), isFalse);
      expect(PermissionService.canManageEvents(studentA), isFalse);
      expect(PermissionService.canManageAccounts(teacher), isFalse);
      expect(PermissionService.canManageAccounts(studentA), isFalse);
    });

    test('ne peut pas désactiver son propre compte', () {
      expect(PermissionService.canDisableAccount(admin, studentA), isTrue);
      expect(PermissionService.canDisableAccount(admin, admin), isFalse);
      expect(PermissionService.canDisableAccount(teacher, studentA), isFalse);
    });

    test('la liste des comptes gérables exclut la session courante', () {
      final List<UserAccount> managed = PermissionService.manageableAccounts(
        admin,
        <UserAccount>[admin, teacher, studentA],
      );

      expect(managed.map((UserAccount account) => account.id), <String>[
        teacher.id,
        studentA.id,
      ]);
      expect(
        PermissionService.manageableAccounts(studentA, <UserAccount>[
          admin,
          teacher,
          studentA,
        ]),
        isEmpty,
      );
    });
  });

  group('Étudiant', () {
    test('consulte tous les événements et gère seulement ses favoris', () {
      expect(PermissionService.canViewEvents(studentA), isTrue);
      expect(PermissionService.canFavoriteEvents(studentA), isTrue);
      expect(PermissionService.canFavoriteEvents(teacher), isFalse);
      expect(PermissionService.canFavoriteEvents(admin), isFalse);
      expect(PermissionService.canManageProfile(studentA), isTrue);
      expect(PermissionService.canManageProfile(teacher), isFalse);
    });

    test('ne voit que ses tâches personnelles et celles de son groupe', () {
      final List<StudyTask> visible = PermissionService.visibleTasks(
        studentA,
        <StudyTask>[personalA, personalB, publishedA, publishedB],
      );

      expect(visible.map((StudyTask task) => task.id), <String>[
        personalA.id,
        publishedA.id,
      ]);
      expect(PermissionService.canSeeTask(studentA, personalB), isFalse);
      expect(PermissionService.canSeeTask(studentA, publishedB), isFalse);
      expect(PermissionService.canSeeTask(studentA, publishedA), isTrue);
    });

    test('coche une tâche de son groupe sans toucher à celle des autres', () {
      expect(PermissionService.canToggleTask(studentA, publishedA), isTrue);
      expect(PermissionService.canToggleTask(studentB, publishedA), isFalse);
      expect(PermissionService.canToggleTask(studentA, personalA), isTrue);
      expect(PermissionService.canToggleTask(studentA, personalB), isFalse);
      expect(PermissionService.canToggleTask(teacher, publishedA), isFalse);
    });

    test('ne peut pas modifier une publication', () {
      expect(PermissionService.canEditTask(studentA, publishedA), isFalse);
      expect(PermissionService.canDeleteTask(studentA, publishedA), isFalse);
      expect(PermissionService.canEditTask(studentA, personalA), isTrue);
      expect(PermissionService.canEditTask(studentB, personalA), isFalse);
    });
  });

  group('Enseignant', () {
    test('publie des tâches mais ne gère pas les événements', () {
      expect(PermissionService.canPublishTask(teacher), isTrue);
      expect(PermissionService.canPublishTask(studentA), isFalse);
      expect(PermissionService.canPublishTask(admin), isFalse);
      expect(PermissionService.canManageEvents(teacher), isFalse);
      expect(PermissionService.canFavoriteEvents(teacher), isFalse);
      expect(PermissionService.canManageProfile(teacher), isFalse);
    });

    test('ne modifie et ne supprime que ses propres publications', () {
      expect(PermissionService.canEditTask(teacher, publishedA), isTrue);
      expect(PermissionService.canDeleteTask(teacher, publishedA), isTrue);
      expect(PermissionService.canEditTask(teacher, publishedB), isFalse);
      expect(PermissionService.canDeleteTask(teacher, publishedB), isFalse);
      expect(PermissionService.canEditTask(teacher, personalA), isFalse);
      expect(PermissionService.canEditTask(admin, publishedA), isFalse);
    });

    test('ne voit que les publications dont il est l’auteur', () {
      final List<StudyTask> visible = PermissionService.visibleTasks(
        teacher,
        <StudyTask>[personalA, publishedA, publishedB],
      );

      expect(visible.map((StudyTask task) => task.id), <String>[publishedA.id]);
      expect(PermissionService.canSeeTask(teacher, publishedA), isTrue);
      expect(PermissionService.canSeeTask(teacher, publishedB), isFalse);
    });
  });
}
