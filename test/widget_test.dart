import 'package:campus_buddy/main.dart';
import 'package:campus_buddy/screens/home_screen.dart';
import 'package:campus_buddy/widgets/event_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_fonts.dart';

Future<void> prepare(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const CampusBuddyApp());
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestFonts);

  testWidgets('La navigation par onglets affiche les trois écrans principaux', (
    WidgetTester tester,
  ) async {
    await prepare(tester);

    expect(find.text('CampusBuddy'), findsOneWidget);
    expect(find.text('Événements à venir'), findsOneWidget);

    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();
    expect(find.text('Mon planning'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Informations personnelles'), findsOneWidget);
  });

  testWidgets('Le détail reçoit un modèle et retourne une copie mise à jour', (
    WidgetTester tester,
  ) async {
    await prepare(tester);

    await tester.ensureVisible(find.byType(EventCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(EventCard).first);
    await tester.pumpAndSettle(const Duration(milliseconds: 300));

    expect(find.text('À propos'), findsOneWidget);
    expect(find.text('Atelier Flutter & Material 3'), findsWidgets);

    await tester.tap(find.byTooltip('Ajouter aux favoris'));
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

    await tester.enterText(
      find.byType(TextField).first,
      'Réviser pour l’examen',
    );
    await tester.tap(find.text('Ajouter au planning'));
    await tester.pumpAndSettle();

    expect(find.text('Réviser pour l’examen'), findsWidgets);
  });
}
