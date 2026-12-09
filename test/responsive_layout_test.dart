import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/main.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_fonts.dart';

/// Vérifie que l'application reste utilisable à toutes les largeurs : petit
/// téléphone, téléphone standard, tablette et bureau.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestFonts);

  final UserAccount student = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.student,
  );
  final UserAccount admin = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.admin,
  );
  final UserAccount teacher = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.teacher,
  );

  Future<void> openEveryTab(
    WidgetTester tester,
    Size logicalSize, {
    UserAccount? initialUser,
  }) async {
    tester.view.physicalSize = logicalSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(CampusBuddyApp(initialUser: initialUser));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'démarrage $logicalSize');
    if (initialUser == null) return;

    final String workspaceLabel = switch (initialUser.role) {
      UserRole.admin => 'Administration',
      UserRole.teacher => 'Mes tâches',
      UserRole.student => 'Planning',
    };
    for (final String label in <String>[
      'Accueil',
      workspaceLabel,
      'Assistant',
      'Profil',
    ]) {
      final Finder target = find.text(label).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$label à $logicalSize');
    }
  }

  testWidgets('petit téléphone 320 × 568', (WidgetTester tester) async {
    await openEveryTab(tester, const Size(320, 568), initialUser: student);
  });

  testWidgets('téléphone standard 390 × 844', (WidgetTester tester) async {
    await openEveryTab(tester, const Size(390, 844), initialUser: student);
  });

  testWidgets('tablette 768 × 1024', (WidgetTester tester) async {
    await openEveryTab(tester, const Size(768, 1024), initialUser: student);
  });

  testWidgets('bureau 1280 × 800 : rail latéral', (WidgetTester tester) async {
    await openEveryTab(tester, const Size(1280, 800), initialUser: student);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('bureau : espace administration', (WidgetTester tester) async {
    await openEveryTab(tester, const Size(1280, 800), initialUser: admin);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('tablette large 1024 × 768 : rail compact', (
    WidgetTester tester,
  ) async {
    await openEveryTab(tester, const Size(1024, 768), initialUser: student);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('tablette large : espace administration', (
    WidgetTester tester,
  ) async {
    await openEveryTab(tester, const Size(1024, 768), initialUser: admin);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('écran de connexion sur petit téléphone', (
    WidgetTester tester,
  ) async {
    await openEveryTab(tester, const Size(320, 568));
    expect(find.text('Connexion'), findsOneWidget);
  });

  testWidgets('espace enseignant sur petit téléphone 320 × 568', (
    WidgetTester tester,
  ) async {
    await openEveryTab(tester, const Size(320, 568), initialUser: teacher);
  });

  testWidgets('espace enseignant sur téléphone standard 390 × 844', (
    WidgetTester tester,
  ) async {
    await openEveryTab(tester, const Size(390, 844), initialUser: teacher);
  });

  testWidgets('espace enseignant sur tablette 768 × 1024', (
    WidgetTester tester,
  ) async {
    await openEveryTab(tester, const Size(768, 1024), initialUser: teacher);
  });

  testWidgets('bureau : espace enseignant', (WidgetTester tester) async {
    await openEveryTab(tester, const Size(1280, 800), initialUser: teacher);
    expect(find.byType(NavigationRail), findsOneWidget);
  });
}
