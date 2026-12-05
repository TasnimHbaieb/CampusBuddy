import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/main.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/widgets/event_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_fonts.dart';

/// Génère les captures d'écran de documentation avec :
///   flutter test --update-goldens test/screenshots_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestFonts);

  final DateTime fixedClock = DateTime(2026, 12, 2, 10);
  final UserAccount student = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.student,
  );

  Future<void> prepare(WidgetTester tester) async {
    // 390 x 844 pixels logiques, soit un smartphone standard en @3x.
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CampusBuddyApp(initialUser: student, aiClock: () => fixedClock),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Capture - Accueil', (WidgetTester tester) async {
    await prepare(tester);
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('../screenshots/01_accueil.png'),
    );
  });

  testWidgets('Capture - Planning', (WidgetTester tester) async {
    await prepare(tester);
    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('../screenshots/02_planning.png'),
    );
  });

  testWidgets('Capture - Profil', (WidgetTester tester) async {
    await prepare(tester);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('../screenshots/03_profil.png'),
    );
  });

  testWidgets('Capture - Détail événement', (WidgetTester tester) async {
    await prepare(tester);
    await tester.ensureVisible(find.byType(EventCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(EventCard).first);
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(Scaffold).last,
      matchesGoldenFile('../screenshots/04_detail_evenement.png'),
    );
  });

  testWidgets('Capture - Assistant IA', (WidgetTester tester) async {
    await prepare(tester);
    await tester.tap(find.text('Assistant'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('../screenshots/06_assistant_ia.png'),
    );
  });

  testWidgets('Capture - Réponse de l’assistant', (WidgetTester tester) async {
    await prepare(tester);
    await tester.tap(find.text('Assistant'));
    await tester.pumpAndSettle();
    final Finder suggestion = find.text('Événements culturels');
    await tester.ensureVisible(suggestion);
    await tester.pumpAndSettle();
    await tester.tap(suggestion);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('../screenshots/07_assistant_reponse.png'),
    );
  });

  testWidgets('Capture - Assistant sur écran large', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1287, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CampusBuddyApp(initialUser: student, aiClock: () => fixedClock),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Assistant'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('../screenshots/08_assistant_ecran_large.png'),
    );
  });

  testWidgets('Capture - Accueil sur écran large', (WidgetTester tester) async {
    // Fenêtre de bureau : le contenu doit rester centré et passer en deux
    // colonnes au lieu de s'étirer sur toute la largeur.
    tester.view.physicalSize = const Size(1287, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CampusBuddyApp(initialUser: student, aiClock: () => fixedClock),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('../screenshots/05_accueil_ecran_large.png'),
    );
  });
}
