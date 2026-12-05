import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_category.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/services/auth_service.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final UserAccount admin = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.admin,
  );
  final UserAccount teacher = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.teacher,
  );
  final UserAccount student = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.student,
  );
  final UserAccount secondStudent = UserAccount(
    id: 'user-student-3',
    name: 'Nora Diallo',
    email: 'nora.diallo@etudiant.univ.fr',
    password: MockData.demoPassword,
    role: UserRole.student,
    group: 'Groupe A',
    classId: 'class-l3',
    groupId: 'group-a',
  );

  test(
    'une publication enseignant reste visible après changement de compte',
    () async {
      final CampusDataController controller = CampusDataController(
        currentUser: teacher,
      );
      addTearDown(controller.dispose);

      await controller.addTask(
        StudyTask(
          id: 'task-shared',
          title: 'Publication partagée',
          course: 'Génie logiciel',
          due: DateTime(2026, 12, 10, 18),
          priority: TaskPriority.urgent,
          ownerId: teacher.id,
          groupId: 'group-a',
          isPublished: true,
        ),
      );

      expect(controller.taskById('task-shared'), isNotNull);
      expect(
        controller.visibleTasks.map((StudyTask task) => task.id),
        contains('task-shared'),
      );

      controller.signOut();
      controller.signIn(student);

      expect(controller.currentUser?.id, student.id);
      expect(
        () => controller.visibleTasks.singleWhere(
          (StudyTask task) => task.id == 'task-shared',
        ),
        returnsNormally,
      );
    },
  );

  test('l’état coché d’une publication est propre à chaque étudiant', () async {
    final CampusDataController controller = CampusDataController(
      accounts: <UserAccount>[...MockData.accounts, secondStudent],
      currentUser: student,
    );
    addTearDown(controller.dispose);
    const String taskId = 'task-teacher-1';

    await controller.toggleTask(taskId, true);

    expect(controller.taskById(taskId)?.isDoneFor(student.id), isTrue);
    expect(controller.taskById(taskId)?.isDoneFor(secondStudent.id), isFalse);

    controller.signIn(secondStudent);

    expect(controller.taskById(taskId)?.isDoneFor(secondStudent.id), isFalse);
    expect(controller.taskById(taskId)?.isDoneFor(student.id), isTrue);

    await controller.toggleTask(taskId, true);

    expect(controller.taskById(taskId)?.isDoneFor(secondStudent.id), isTrue);
    expect(controller.taskById(taskId)?.isDoneFor(student.id), isTrue);

    controller.signIn(student);
    await controller.toggleTask(taskId, false);

    expect(controller.taskById(taskId)?.isDoneFor(student.id), isFalse);
    expect(controller.taskById(taskId)?.isDoneFor(secondStudent.id), isTrue);
  });

  test('seule l’administration modifie les événements', () {
    final CampusDataController controller = CampusDataController(
      currentUser: student,
    );
    addTearDown(controller.dispose);
    final CampusEvent original = MockData.events.first;
    final CampusEvent updated = original.copyWith(title: 'Titre modifié');

    controller.replaceEvent(updated);
    controller.addEvent(
      CampusEvent(
        id: 'evt-admin-only',
        title: 'Événement interdit',
        description: 'Ne doit pas être ajouté.',
        category: EventCategory.study,
        start: DateTime(2026, 12, 20, 10),
        location: 'Salle test',
        imageAsset: 'assets/images/event_study.png',
        tags: const <String>[],
      ),
    );
    expect(controller.eventById(original.id)?.title, original.title);
    expect(controller.eventById('evt-admin-only'), isNull);
    expect(controller.removeEvent(original.id), isNull);

    controller.signIn(admin);
    controller.replaceEvent(updated);
    expect(controller.eventById(original.id)?.title, 'Titre modifié');

    controller.addEvent(
      CampusEvent(
        id: 'evt-admin-only',
        title: 'Événement administration',
        description: 'Créé par un administrateur.',
        category: EventCategory.study,
        start: DateTime(2026, 12, 20, 10),
        location: 'Salle test',
        imageAsset: 'assets/images/event_study.png',
        tags: const <String>[],
      ),
    );
    expect(controller.eventById('evt-admin-only'), isNotNull);
    expect(controller.removeEvent('evt-admin-only')?.id, 'evt-admin-only');
    expect(controller.eventById('evt-admin-only'), isNull);
  });

  test(
    'l’administration peut désactiver un compte, pas le supprimer',
    () async {
      final CampusDataController controller = CampusDataController(
        currentUser: admin,
      );
      addTearDown(controller.dispose);

      await controller.updateAccount(student.copyWith(isActive: false));

      final AuthResult result = await AuthService(accounts: controller.accounts)
          .signIn(student.email, student.password);

      expect(result.isSuccess, isFalse);
      expect(result.error, contains('désactivé'));

      await controller.updateAccount(student.copyWith(isActive: true));

      expect(
        (await AuthService(
          accounts: controller.accounts,
        ).signIn(student.email, student.password)).isSuccess,
        isTrue,
      );
    },
  );

  test(
    'un enseignant ne peut pas modifier la publication d’un autre',
    () async {
      final UserAccount otherTeacher = UserAccount(
        id: 'user-teacher-2',
        name: 'Marc Petit',
        email: 'marc.petit@campus.fr',
        password: MockData.demoPassword,
        role: UserRole.teacher,
        group: 'Groupe B',
        classIds: const <String>['class-l3'],
      );
      final CampusDataController controller = CampusDataController(
        accounts: <UserAccount>[...MockData.accounts, otherTeacher],
        currentUser: otherTeacher,
      );
      addTearDown(controller.dispose);

      final StudyTask original = controller.taskById('task-teacher-1')!;
      await controller.updateTask(original.copyWith(title: 'Titre détourné'));

      expect(controller.taskById('task-teacher-1')?.title, original.title);
      expect(controller.visibleTasks, isEmpty);
    },
  );
}
