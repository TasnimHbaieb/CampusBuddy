import 'dart:io';

import 'package:campus_buddy/data/database/campus_database.dart';
import 'package:campus_buddy/data/database/password_hasher.dart';
import 'package:campus_buddy/data/repositories/campus_repository.dart';
import 'package:campus_buddy/models/school_class.dart';
import 'package:campus_buddy/models/school_group.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/services/auth_service.dart';
import 'package:campus_buddy/services/permission_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CampusRepository repository;

  setUp(() async {
    repository = CampusRepository(
      await CampusDatabase.open(path: inMemoryDatabasePath, seedDemoData: true),
    );
  });

  tearDown(() async {
    await repository.close();
  });

  Future<UserAccount> user(String email) async {
    final UserAccount? account = await repository.userByEmail(email);
    expect(account, isNotNull, reason: email);
    return account!;
  }

  Future<StudyTask> publishedTask({
    required String id,
    required String title,
    required String ownerId,
    required String classId,
    String? groupId,
  }) async {
    final StudyTask task = StudyTask(
      id: id,
      title: title,
      course: 'Génie logiciel',
      description: 'Travail à rendre.',
      due: DateTime.now().add(const Duration(days: 3)),
      priority: TaskPriority.urgent,
      ownerId: ownerId,
      classId: classId,
      groupId: groupId,
      isPublished: true,
    );
    await repository.insertTask(task);
    return task;
  }

  test('le premier administrateur est créé une seule fois', () async {
    expect(await repository.hasAdmin(), isFalse);

    await repository.createFirstAdmin(
      name: 'Tasnim Hbaieb',
      email: 'Tasnim.Hbaieb@Campus.fr',
      password: 'Admin2026!',
    );

    expect(await repository.hasAdmin(), isTrue);
    final UserAccount admin = await user('tasnim.hbaieb@campus.fr');
    expect(admin.role, UserRole.admin);
    expect(admin.isActive, isTrue);

    await expectLater(
      repository.createFirstAdmin(
        name: 'Second administrateur',
        email: 'second@campus.fr',
        password: 'Admin2026!',
      ),
      throwsA(isA<StateError>()),
    );
    expect(await repository.users(), hasLength(4));
  });

  test('le mot de passe n’est jamais stocké en clair', () async {
    final UserAccount teacher = await user('sirine.jmal@escs.rnu.tn');
    expect(teacher.passwordHash, isNotNull);
    expect(teacher.passwordHash, startsWith('pbkdf2_sha256\$'));
    expect(teacher.passwordHash, isNot(contains('campus2026')));
    expect(PasswordHasher.verify('campus2026', teacher.passwordHash), isTrue);
    expect(PasswordHasher.verify('mauvais', teacher.passwordHash), isFalse);

    final List<Map<String, Object?>> rows = await repository.database.db.query(
      'users',
      columns: <String>['password_hash'],
    );
    for (final Map<String, Object?> row in rows) {
      expect('${row['password_hash']}', isNot(equals('campus2026')));
    }

    final AuthResult result = await AuthService(repository: repository)
        .signIn(teacher.email, 'campus2026');
    expect(result.isSuccess, isTrue);
  });

  test('crée, modifie, désactive puis supprime des utilisateurs', () async {
    final UserAccount created = UserAccount(
      id: 'user-teacher-2',
      name: 'Marc Petit',
      email: 'marc.petit@campus.fr',
      role: UserRole.teacher,
      classIds: const <String>['class-l3'],
    );

    await repository.insertUser(created, password: 'Enseignant2026!');
    UserAccount loaded = await user('marc.petit@campus.fr');
    expect(loaded.name, 'Marc Petit');
    expect(loaded.classIds, <String>['class-l3']);
    expect(loaded.isActive, isTrue);

    await repository.setTeacherClasses('user-teacher-2', <String>[
      'class-l3',
      'class-m1',
    ]);
    loaded = await user('marc.petit@campus.fr');
    expect(loaded.classIds.toSet(), <String>{'class-l3', 'class-m1'});

    await repository.updateUser(
      loaded.copyWith(name: 'Marc Petit-Roux', isActive: false),
      newPassword: 'Nouveau2026!',
    );
    loaded = await user('marc.petit@campus.fr');
    expect(loaded.name, 'Marc Petit-Roux');
    expect(loaded.isActive, isFalse);
    expect(
      (await AuthService(
        repository: repository,
      ).signIn(loaded.email, 'Nouveau2026!')).error,
      contains('désactivé'),
    );

    await repository.resetPassword('user-teacher-2', 'Reinit2026!');
    await repository.setUserActive('user-teacher-2', true);
    expect(
      (await AuthService(
        repository: repository,
      ).signIn(loaded.email, 'Reinit2026!')).isSuccess,
      isTrue,
    );

    await repository.deleteUser('user-teacher-2');
    expect(await repository.userByEmail('marc.petit@campus.fr'), isNull);
  });

  test('gère les classes, les groupes et leurs rattachements', () async {
    await repository.insertClass(
      const SchoolClass(
        id: 'class-m2',
        name: 'Master 2',
        description: 'Deuxième année de master.',
      ),
    );
    await repository.insertGroup(
      const SchoolGroup(id: 'group-m2', name: 'Groupe M2', classId: 'class-m2'),
    );

    expect(
      (await repository.classes()).map((SchoolClass item) => item.name),
      contains('Master 2'),
    );
    final SchoolGroup? group = (await repository.groups())
        .where((SchoolGroup item) => item.id == 'group-m2')
        .firstOrNull;
    expect(group, isNotNull);
    expect(group!.className, 'Master 2');

    await repository.updateClass(
      const SchoolClass(
        id: 'class-m2',
        name: 'Master 2 parcours IA',
        description: 'Parcours intelligence artificielle.',
      ),
    );
    await repository.updateGroup(
      const SchoolGroup(id: 'group-m2', name: 'Groupe IA', classId: 'class-m2'),
    );
    expect((await repository.classes()).last.name, 'Master 2 parcours IA');
    expect(
      (await repository.groups())
          .firstWhere((SchoolGroup item) => item.id == 'group-m2')
          .name,
      'Groupe IA',
    );

    await repository.deleteGroup('group-m2');
    expect(
      (await repository.groups()).any(
        (SchoolGroup item) => item.id == 'group-m2',
      ),
      isFalse,
    );

    await repository.deleteClass('class-m2');
    expect(
      (await repository.classes()).any(
        (SchoolClass item) => item.id == 'class-m2',
      ),
      isFalse,
    );
  });

  test(
    'une publication de groupe est visible du bon groupe uniquement',
    () async {
      final UserAccount teacher = await user('sirine.jmal@escs.rnu.tn');
      final UserAccount groupA = await user(
        'chaima.abessi@etudiant.escs.rnu.tn',
      );
      final UserAccount groupB = await user('nora.diallo@etudiant.escs.rnu.tn');

      await publishedTask(
        id: 'task-group-a',
        title: 'Publication Groupe A',
        ownerId: teacher.id,
        classId: 'class-l3',
        groupId: 'group-a',
      );

      final List<String> visibleA = (await repository.tasksFor(groupA))
          .map((StudyTask task) => task.id)
          .toList();
      final List<String> visibleB = (await repository.tasksFor(groupB))
          .map((StudyTask task) => task.id)
          .toList();

      expect(visibleA, contains('task-group-a'));
      expect(visibleB, isNot(contains('task-group-a')));
      expect(
        PermissionService.canSeeTask(
          groupA,
          (await repository.tasks()).firstWhere(
            (StudyTask task) => task.id == 'task-group-a',
          ),
        ),
        isTrue,
      );
      expect(
        PermissionService.canSeeTask(
          groupB,
          (await repository.tasks()).firstWhere(
            (StudyTask task) => task.id == 'task-group-a',
          ),
        ),
        isFalse,
      );
    },
  );

  test(
    'une publication de classe est visible par tous ses étudiants',
    () async {
      final UserAccount teacher = await user('sirine.jmal@escs.rnu.tn');
      final UserAccount groupA = await user(
        'chaima.abessi@etudiant.escs.rnu.tn',
      );
      final UserAccount groupB = await user('nora.diallo@etudiant.escs.rnu.tn');

      await publishedTask(
        id: 'task-class-l3',
        title: 'Publication Licence 3',
        ownerId: teacher.id,
        classId: 'class-l3',
      );

      expect(
        (await repository.tasksFor(groupA)).map((StudyTask task) => task.id),
        contains('task-class-l3'),
      );
      expect(
        (await repository.tasksFor(groupB)).map((StudyTask task) => task.id),
        contains('task-class-l3'),
      );
    },
  );

  test('une tâche personnelle reste privée à son propriétaire', () async {
    final UserAccount groupA = await user('chaima.abessi@etudiant.escs.rnu.tn');
    final UserAccount groupB = await user('nora.diallo@etudiant.escs.rnu.tn');

    await repository.insertTask(
      StudyTask(
        id: 'task-personal-a',
        title: 'Réviser pour moi',
        course: 'Bases de données',
        due: DateTime.now().add(const Duration(days: 1)),
        priority: TaskPriority.medium,
        ownerId: groupA.id,
        studentId: groupA.id,
        classId: groupA.classId,
        groupId: groupA.groupId,
      ),
    );

    expect(
      (await repository.tasksFor(groupA)).map((StudyTask task) => task.id),
      contains('task-personal-a'),
    );
    expect(
      (await repository.tasksFor(groupB)).map((StudyTask task) => task.id),
      isNot(contains('task-personal-a')),
    );
  });

  test('l’état coché d’une publication est stocké par étudiant', () async {
    final UserAccount teacher = await user('sirine.jmal@escs.rnu.tn');
    final UserAccount groupA = await user('chaima.abessi@etudiant.escs.rnu.tn');
    final UserAccount groupB = await user('nora.diallo@etudiant.escs.rnu.tn');

    await publishedTask(
      id: 'task-completion',
      title: 'Publication avec suivi',
      ownerId: teacher.id,
      classId: 'class-l3',
      groupId: 'group-a',
    );
    await repository.setCompletion('task-completion', groupA.id, isDone: true);

    final StudyTask afterA = (await repository.tasks()).firstWhere(
      (StudyTask task) => task.id == 'task-completion',
    );
    expect(afterA.completedBy, contains(groupA.id));
    expect(afterA.completedBy, isNot(contains(groupB.id)));

    await repository.setCompletion('task-completion', groupA.id, isDone: false);
    final StudyTask afterUndo = (await repository.tasks()).firstWhere(
      (StudyTask task) => task.id == 'task-completion',
    );
    expect(afterUndo.completedBy, isEmpty);
  });

  test('les statistiques sont calculées depuis SQLite', () async {
    final Map<String, int> stats = await repository.statistics();
    expect(stats['classes'], 2);
    expect(stats['groups'], 3);
    expect(stats['teachers'], 1);
    expect(stats['students'], 2);
    expect(stats['published_tasks'], 1);
    expect(stats['completions'], 0);
  });

  test('les données survivent à la fermeture et à la réouverture', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'campus_buddy_db_test_',
    );
    final String path = p.join(directory.path, 'campus_buddy.db');
    addTearDown(() async {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    });

    CampusRepository first = CampusRepository(
      await CampusDatabase.open(path: path, seedDemoData: true),
    );
    await first.createFirstAdmin(
      name: 'Admin Persistant',
      email: 'admin.persistant@campus.fr',
      password: 'Admin2026!',
    );
    await first.insertClass(
      const SchoolClass(id: 'class-persist', name: 'Classe persistante'),
    );
    await first.insertUser(
      UserAccount(
        id: 'user-persist',
        name: 'Étudiant Persistant',
        email: 'persistant@etudiant.univ.fr',
        role: UserRole.student,
        classId: 'class-persist',
      ),
      password: 'Etudiant2026!',
    );
    await first.close();

    CampusRepository second = CampusRepository(
      await CampusDatabase.open(path: path, seedDemoData: true),
    );
    addTearDown(second.close);

    expect(await second.hasAdmin(), isTrue);
    expect(await second.userByEmail('persistant@etudiant.univ.fr'), isNotNull);
    expect(
      (await second.classes()).any(
        (SchoolClass item) => item.id == 'class-persist',
      ),
      isTrue,
    );
    expect(
      (await AuthService(
        repository: second,
      ).signIn('persistant@etudiant.univ.fr', 'Etudiant2026!')).isSuccess,
      isTrue,
    );
  });
}
