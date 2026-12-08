import 'package:campus_buddy/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestFonts);

  Future<void> pumpLogin(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const CampusBuddyApp());
    await tester.pumpAndSettle();
  }

  testWidgets('le premier écran propose les trois espaces et la connexion', (
    WidgetTester tester,
  ) async {
    await pumpLogin(tester);

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    for (final String role in <String>[
      'Étudiant',
      'Enseignant',
      'Administration',
    ]) {
      expect(find.widgetWithText(ChoiceChip, role), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('un compte étudiant peut être créé depuis l’écran de connexion', (
    WidgetTester tester,
  ) async {
    await pumpLogin(tester);

    await tester.tap(find.text('Pas encore de compte ? Créer un compte'));
    await tester.pumpAndSettle();

    expect(find.text('Créer un compte'), findsWidgets);
    final Finder fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(4));
    await tester.enterText(fields.at(0), 'Yasmine Test');
    await tester.enterText(fields.at(1), 'yasmine.test@etudiant.univ.fr');
    await tester.enterText(fields.at(2), 'Etudiante2026!');
    await tester.enterText(fields.at(3), 'Etudiante2026!');
    await tester.ensureVisible(find.text('Créer mon compte'));
    await tester.tap(find.text('Créer mon compte'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Événements à venir'), findsOneWidget);
  });

  testWidgets('un compte avec un mot de passe différent est refusé', (
    WidgetTester tester,
  ) async {
    await pumpLogin(tester);

    await tester.tap(find.text('Pas encore de compte ? Créer un compte'));
    await tester.pumpAndSettle();

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Yasmine Test');
    await tester.enterText(fields.at(1), 'yasmine.test@etudiant.univ.fr');
    await tester.enterText(fields.at(2), 'Etudiante2026!');
    await tester.enterText(fields.at(3), 'Autre2026!');
    await tester.ensureVisible(find.text('Créer mon compte'));
    await tester.tap(find.text('Créer mon compte'));
    await tester.pumpAndSettle();

    expect(find.text('Connexion'), findsNothing);
    expect(
      find.text('Les deux mots de passe ne correspondent pas.'),
      findsOneWidget,
    );
  });
}
