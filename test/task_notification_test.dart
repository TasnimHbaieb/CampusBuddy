import 'package:campus_buddy/data/database/campus_database.dart';
import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/data/repositories/campus_repository.dart';
import 'package:campus_buddy/main.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart' show inMemoryDatabasePath;

import 'test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestFonts);

  final UserAccount student = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.student,
  );
  final UserAccount otherStudent = MockData.accounts.firstWhere(
    (UserAccount account) => account.email.startsWith('nora.'),
  );
  final UserAccount teacher = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.teacher,
  );

  StudyTask classWideTask() {
    return StudyTask(
      id: 'task-classe',
      title: 'Étude de cas en marketing',
      course: 'Marketing',
      description: 'Préparer la synthèse.',
      due: DateTime(2026, 12, 18, 18),
      priority: TaskPriority.medium,
      ownerId: teacher.id,
      classId: 'class-l3',
      className: 'Licence 3',
      teacherName: teacher.name,
      isPublished: true,
      createdAt: DateTime(2026, 12, 1, 9),
    );
  }

  group('Notifications en mémoire', () {
    test(
      'une publication ciblée est signalée puis marquée comme lue',
      () async {
        final CampusDataController data = CampusDataController(
          currentUser: student,
        );
        addTearDown(data.dispose);

        expect(
          data.unreadPublishedTasks.map((StudyTask task) => task.id),
          contains('task-teacher-1'),
        );

        await data.markTaskNotificationsRead();

        expect(data.unreadPublishedTasks, isEmpty);
        expect(data.unreadTaskCount, 0);
      },
    );

    test('un étudiant d’un autre groupe ne reçoit pas la publication', () {
      final CampusDataController data = CampusDataController(
        currentUser: otherStudent,
      );
      addTearDown(data.dispose);

      expect(
        data.unreadPublishedTasks.map((StudyTask task) => task.id),
        isNot(contains('task-teacher-1')),
      );
    });

    test(
      'la lecture d’un étudiant ne masque pas la notification des autres',
      () async {
        final CampusDataController data = CampusDataController(
          currentUser: student,
          tasks: <StudyTask>[classWideTask()],
        );
        addTearDown(data.dispose);

        expect(
          data.unreadPublishedTasks.map((StudyTask task) => task.id),
          contains('task-classe'),
        );

        await data.markTaskNotificationsRead();
        expect(data.unreadPublishedTasks, isEmpty);

        data.signIn(otherStudent);
        expect(
          data.unreadPublishedTasks.map((StudyTask task) => task.id),
          contains('task-classe'),
        );
      },
    );

    test('un enseignant ne reçoit pas de notification de tâche', () {
      final CampusDataController data = CampusDataController(
        currentUser: teacher,
      );
      addTearDown(data.dispose);

      expect(data.unreadPublishedTasks, isEmpty);
    });
  });

  group('Notifications persistées dans SQLite', () {
    late CampusRepository repository;

    setUp(() async {
      repository = CampusRepository(
        await CampusDatabase.open(
          path: inMemoryDatabasePath,
          seedDemoData: true,
        ),
      );
    });

    tearDown(() async {
      await repository.close();
    });

    test(
      'publier une tâche notifie l’étudiant ciblé, pas les autres',
      () async {
        final UserAccount teacherAccount = (await repository.userByEmail(
          'sirine.jmal@escs.rnu.tn',
        ))!;
        final UserAccount target = (await repository.userByEmail(
          'chaima.abessi@etudiant.escs.rnu.tn',
        ))!;
        final UserAccount outsider = (await repository.userByEmail(
          'nora.diallo@etudiant.escs.rnu.tn',
        ))!;

        final CampusDataController data = CampusDataController(
          repository: repository,
        );
        addTearDown(data.dispose);
        await data.signInPersisted(teacherAccount);

        final StudyTask task = StudyTask(
          id: 'task-notify-1',
          title: 'Étude de cas marketing',
          course: 'Marketing',
          description: 'Préparer une synthèse de deux pages.',
          due: DateTime.now().add(const Duration(days: 5)),
          priority: TaskPriority.medium,
          ownerId: teacherAccount.id,
          classId: 'class-l3',
          groupId: 'group-a',
          isPublished: true,
          createdAt: DateTime.now(),
        );
        final bool created = (await data.addTask(task)).isSuccess;
        expect(created, isTrue);

        await data.signInPersisted(target);
        expect(
          data.unreadPublishedTasks.map((StudyTask item) => item.id),
          contains('task-notify-1'),
        );

        await data.markTaskNotificationsRead();
        expect(data.unreadPublishedTasks, isEmpty);

        final CampusDataController reopened = CampusDataController(
          repository: repository,
        );
        addTearDown(reopened.dispose);
        await reopened.signInPersisted(target);
        expect(reopened.unreadPublishedTasks, isEmpty);

        await reopened.signInPersisted(outsider);
        expect(
          reopened.unreadPublishedTasks.map((StudyTask item) => item.id),
          isNot(contains('task-notify-1')),
        );
      },
    );
  });

  testWidgets('le planning affiche le bandeau et le panneau de notifications', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(CampusBuddyApp(initialUser: student));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle tâche publiée'), findsOneWidget);
    expect(find.text('Rapport de stage – version finale'), findsWidgets);

    await tester.tap(find.text('Voir'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Rapport de stage – version finale'), findsWidgets);

    await tester.tap(find.text('J’ai compris'));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle tâche publiée'), findsNothing);
  });
}
