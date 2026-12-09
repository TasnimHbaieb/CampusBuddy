import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/main.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/screens/ai_assistant_screen.dart';
import 'package:campus_buddy/screens/home_screen.dart';
import 'package:campus_buddy/screens/planner_screen.dart';
import 'package:campus_buddy/widgets/event_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_fonts.dart';

final UserAccount student = MockData.accounts.firstWhere(
  (UserAccount account) => account.role == UserRole.student,
);
final String profileFirstName = MockData.initialProfile.name.split(' ').first;

Future<void> prepare(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(CampusBuddyApp(initialUser: student));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestFonts);

  testWidgets(
    'La navigation par onglets affiche les quatre écrans principaux',
    (WidgetTester tester) async {
      await prepare(tester);

      expect(find.text('CampusBuddy'), findsOneWidget);
      expect(find.text('Événements à venir'), findsOneWidget);

      await tester.tap(find.text('Planning'));
      await tester.pumpAndSettle();
      expect(find.text('Mon planning'), findsOneWidget);

      await tester.tap(find.text('Assistant'));
      await tester.pumpAndSettle();
      expect(find.text('CampusBuddy AI'), findsOneWidget);
      expect(find.textContaining('Bonjour, $profileFirstName'), findsOneWidget);
      expect(
        find.text('Analyse locale · aucune donnée envoyée'),
        findsOneWidget,
      );

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Informations personnelles'), findsOneWidget);
    },
  );

  testWidgets('Le détail reçoit un modèle et retourne une copie mise à jour', (
    WidgetTester tester,
  ) async {
    await prepare(tester);

    await tester.ensureVisible(find.byType(EventCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(EventCard).first);
    await tester.pumpAndSettle(const Duration(milliseconds: 300));

    expect(find.text('À propos'), findsOneWidget);
    expect(
      find.text('Atelier : business plan & étude de marché'),
      findsWidgets,
    );

    // Le premier événement de démonstration est déjà en favori : le bouton
    // propose donc de le retirer.
    await tester.tap(find.byTooltip('Retirer des favoris'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Retour à l’accueil'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(EventCard), findsWidgets);
  });

  testWidgets('Le formulaire de planning ajoute une tâche', (
    WidgetTester tester,
  ) async {
    await prepare(tester);

    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();

    final Finder planner = find.byType(PlannerScreen);
    await tester.enterText(
      find.descendant(of: planner, matching: find.byType(TextField)).first,
      'Réviser pour l’examen',
    );
    await tester.tap(find.text('Ajouter au planning'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Réviser pour l’examen'),
      250,
      scrollable: find
          .descendant(of: planner, matching: find.byType(Scrollable))
          .first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Réviser pour l’examen'), findsOneWidget);
  });

  testWidgets('L’entrée de l’accueil ouvre l’onglet Assistant', (
    WidgetTester tester,
  ) async {
    await prepare(tester);

    await tester.tap(find.text('CampusBuddy AI'));
    await tester.pumpAndSettle();

    expect(find.text('Analyse locale · aucune donnée envoyée'), findsOneWidget);
    expect(find.textContaining('Bonjour, $profileFirstName'), findsOneWidget);
  });

  testWidgets('L’assistant voit une tâche ajoutée dans le planning', (
    WidgetTester tester,
  ) async {
    await prepare(tester);

    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find
          .descendant(
            of: find.byType(PlannerScreen),
            matching: find.byType(TextField),
          )
          .first,
      'Tâche partagée avec l’IA',
    );
    await tester.pump();
    await tester.tap(find.text('Ajouter au planning'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Assistant'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find
          .descendant(
            of: find.byType(AiAssistantScreen),
            matching: find.byType(TextField),
          )
          .last,
      'Organise mes tâches',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Envoyer la question'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Tâche partagée avec l’IA'), findsWidgets);
    expect(find.text('Proposition de planning'), findsOneWidget);
  });

  testWidgets('Un plan appliqué dans l’assistant apparaît dans le planning', (
    WidgetTester tester,
  ) async {
    await prepare(tester);

    await tester.tap(find.text('Assistant'));
    await tester.pumpAndSettle();

    final Finder suggestion = find.text('Organise mes tâches');
    await tester.ensureVisible(suggestion);
    await tester.pumpAndSettle();
    await tester.tap(suggestion);
    await tester.pumpAndSettle();

    final Finder apply = find.text('Ajouter ces créneaux');
    await tester.ensureVisible(apply);
    await tester.pumpAndSettle();
    await tester.tap(apply);
    await tester.pumpAndSettle();

    expect(find.text('Créneaux ajoutés'), findsOneWidget);

    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Créneau IA ·'), findsWidgets);
    expect(find.text('Créneau proposé par l’IA'), findsWidgets);
  });
}
