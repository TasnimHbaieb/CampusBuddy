import 'package:campus_buddy/data/database/campus_database.dart';
import 'package:campus_buddy/data/repositories/campus_repository.dart';
import 'package:campus_buddy/main.dart';
import 'package:campus_buddy/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestFonts);

  Future<void> pumpUntilReady(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      if (find.byType(LoginScreen).evaluate().isNotEmpty) break;
    }
  }

  Future<CampusRepository> openRepository(WidgetTester tester) async {
    final CampusRepository repository = (await tester.runAsync(
      () async => CampusRepository(
        await CampusDatabase.open(path: inMemoryDatabasePath),
      ),
    ))!;
    addTearDown(repository.close);
    return repository;
  }

  testWidgets('le démarrage avec la base locale affiche la connexion', (
    WidgetTester tester,
  ) async {
    final CampusRepository repository = await openRepository(tester);

    await tester.pumpWidget(CampusBuddyApp(repository: repository));
    await pumpUntilReady(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(LoginScreen), findsOneWidget);
    // Le premier lancement ne doit plus imposer la création d'un administrateur.
    expect(find.text('Premier administrateur'), findsNothing);
    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('chaima.abessi@etudiant.escs.rnu.tn'), findsOneWidget);
  });

  testWidgets('l’administration est proposée sans bloquer les autres espaces', (
    WidgetTester tester,
  ) async {
    final CampusRepository repository = await openRepository(tester);

    await tester.pumpWidget(CampusBuddyApp(repository: repository));
    await pumpUntilReady(tester);

    final Finder adminChip = find.widgetWithText(ChoiceChip, 'Administration');
    await tester.ensureVisible(adminChip);
    await tester.tap(adminChip);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // Invitation à créer le premier administrateur, sans remplacer la connexion
    // des autres espaces.
    expect(find.text('Créer le compte administration'), findsWidgets);
    expect(find.text('Étudiant'), findsOneWidget);
    expect(find.text('Enseignant'), findsOneWidget);
  });

  testWidgets('la création du premier administrateur tient sur petit écran', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final CampusRepository repository = await openRepository(tester);
    await tester.pumpWidget(CampusBuddyApp(repository: repository));
    await pumpUntilReady(tester);

    final Finder adminChip = find.widgetWithText(ChoiceChip, 'Administration');
    await tester.ensureVisible(adminChip);
    await tester.tap(adminChip);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final Finder create = find.text('Créer le compte administration').first;
    await tester.ensureVisible(create);
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(TextFormField), findsNWidgets(4));
  });
}
