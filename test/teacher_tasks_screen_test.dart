import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/screens/teacher_tasks_screen.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:campus_buddy/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestFonts);

  final UserAccount teacher = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.teacher,
  );

  Future<CampusDataController> pumpScreen(
    WidgetTester tester, {
    required Size size,
    List<StudyTask> tasks = const <StudyTask>[],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final CampusDataController data = CampusDataController(
      currentUser: teacher,
      tasks: tasks,
    );
    addTearDown(data.dispose);
    await tester.pumpWidget(
      CampusDataScope(
        controller: data,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: TeacherTasksScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return data;
  }

  testWidgets('aucune publication : aucun débordement ni rappel inutile', (
    WidgetTester tester,
  ) async {
    await pumpScreen(tester, size: const Size(320, 568));

    expect(tester.takeException(), isNull);
    expect(find.text('Aucune publication'), findsOneWidget);
    expect(find.textContaining('propres publications'), findsNothing);
    // L'action de publication reste accessible depuis l'état vide.
    expect(find.text('Publier une tâche'), findsOneWidget);
  });

  testWidgets('les publications existantes tiennent sur petit écran', (
    WidgetTester tester,
  ) async {
    await pumpScreen(tester, size: const Size(320, 568), tasks: MockData.tasks);

    expect(tester.takeException(), isNull);
    expect(find.text('Aucune publication'), findsNothing);
    expect(find.textContaining('propres publications'), findsOneWidget);
    expect(find.textContaining('Publié par'), findsOneWidget);
  });
}
