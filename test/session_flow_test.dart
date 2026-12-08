import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/main.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/screens/planner_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestFonts);

  final UserAccount admin = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.admin,
  );
  final UserAccount teacher = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.teacher,
  );
  final UserAccount student = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.student,
  );

  Future<void> prepare(
    WidgetTester tester, {
    UserAccount? initialUser,
    Size physicalSize = const Size(1170, 2532),
  }) async {
    tester.view.physicalSize = physicalSize;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(CampusBuddyApp(initialUser: initialUser));
    await tester.pumpAndSettle();
  }

  Future<void> chooseRole(WidgetTester tester, UserRole role) async {
    final Finder chip = find.widgetWithText(ChoiceChip, role.label);
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  Future<void> signIn(WidgetTester tester, UserAccount account) async {
    await chooseRole(tester, account.role);
    await tester.enterText(find.byType(TextFormField).first, account.email);
    await tester.enterText(find.byType(TextFormField).last, account.password);
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
  }

  testWidgets('la connexion annonce les comptes fictifs de chaque espace', (
    WidgetTester tester,
  ) async {
    await prepare(tester);

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Comptes de démonstration fictifs'), findsOneWidget);
    expect(find.textContaining(MockData.demoPassword), findsOneWidget);
    for (final UserAccount account in MockData.accounts) {
      await chooseRole(tester, account.role);
      expect(find.text(account.email), findsOneWidget);
    }
  });

  testWidgets('un mauvais mot de passe affiche une erreur sans connecter', (
    WidgetTester tester,
  ) async {
    await prepare(tester);

    await tester.enterText(find.byType(TextFormField).first, student.email);
    await tester.enterText(
      find.byType(TextFormField).last,
      'mauvais-mot-de-passe',
    );
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();

    expect(find.text('Mot de passe incorrect.'), findsOneWidget);
    expect(find.text('Connexion'), findsOneWidget);
  });

  testWidgets('chaque rôle arrive dans son espace après connexion', (
    WidgetTester tester,
  ) async {
    await prepare(tester);
    await signIn(tester, admin);
    expect(
      find.text('Créer, modifier ou supprimer un événement du campus.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();
    await signIn(tester, teacher);
    expect(find.text('Espace enseignant'), findsOneWidget);

    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();
    await signIn(tester, student);
    expect(find.text('Événements à venir'), findsOneWidget);
  });

  testWidgets('la déconnexion revient à la connexion sans historique', (
    WidgetTester tester,
  ) async {
    await prepare(tester, initialUser: admin);

    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();

    expect(find.text('Connexion'), findsOneWidget);
    final BuildContext context = tester.element(find.text('Connexion'));
    expect(Navigator.of(context).canPop(), isFalse);
  });

  testWidgets('une publication enseignant est visible par l’étudiant', (
    WidgetTester tester,
  ) async {
    const String title = 'Publication partagée entre sessions';
    await prepare(tester, initialUser: teacher);

    await tester.tap(find.text('Publier'));
    await tester.pumpAndSettle();

    final Finder fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(3));
    await tester.enterText(fields.at(0), title);
    await tester.enterText(fields.at(1), 'Mathématiques');
    await tester.enterText(fields.at(2), 'À rendre avant la fin du semestre.');

    final Finder publishButton = find.widgetWithText(ElevatedButton, 'Publier');
    await tester.ensureVisible(publishButton);
    await tester.pumpAndSettle();
    await tester.tap(publishButton);
    await tester.pumpAndSettle();

    expect(find.text(title), findsWidgets);

    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();
    await signIn(tester, student);

    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(title),
      250,
      scrollable: find
          .descendant(
            of: find.byType(PlannerScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(find.text(title), findsOneWidget);
  });
}
