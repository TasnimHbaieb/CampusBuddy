import 'dart:async';

import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/ai_message.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/routes.dart';
import 'package:campus_buddy/screens/ai_assistant_screen.dart';
import 'package:campus_buddy/services/ai_context_service.dart';
import 'package:campus_buddy/services/ai_service.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:campus_buddy/theme/app_theme.dart';
import 'package:campus_buddy/widgets/ai_suggestion_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_fonts.dart';

/// Moteur simulé : permet de contrôler le délai, les erreurs et la réponse.
class _FakeAiService implements AiService {
  _FakeAiService({
    this.isRemote = false,
    AiResponse? response,
    this.error,
    this.completer,
  }) : response = response ?? const AiResponse(text: 'Réponse simulée.');

  @override
  final bool isRemote;

  AiResponse response;
  Object? error;
  Completer<AiResponse>? completer;
  int calls = 0;
  final List<String> prompts = <String>[];
  final List<AiContext> contexts = <AiContext>[];

  @override
  Future<AiResponse> respond({
    required String prompt,
    required AiContext context,
    required List<AiMessage> history,
  }) {
    calls++;
    prompts.add(prompt);
    contexts.add(context);
    final Completer<AiResponse>? pending = completer;
    if (pending != null) return pending.future;
    final Object? failure = error;
    if (failure != null) {
      error = null;
      return Future<AiResponse>.error(failure);
    }
    return Future<AiResponse>.value(response);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestFonts);

  final DateTime fixedNow = DateTime(2026, 12, 2, 10);
  final DateTime fixedSlot = DateTime(2026, 12, 3, 18);
  final UserAccount student = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.student,
  );
  final String profileFirstName = MockData.initialProfile.name.split(' ').first;

  Future<CampusDataController> pumpAssistant(
    WidgetTester tester, {
    required AiService service,
    CampusDataController? data,
    ThemeData? theme,
    Size physicalSize = const Size(1170, 2532),
    double devicePixelRatio = 3,
    bool withRouter = false,
  }) async {
    tester.view.physicalSize = physicalSize;
    tester.view.devicePixelRatio = devicePixelRatio;
    addTearDown(tester.view.reset);

    final CampusDataController controller =
        data ?? CampusDataController(currentUser: student);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      CampusDataScope(
        controller: controller,
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          locale: const Locale('fr', 'FR'),
          home: Scaffold(
            body: AiAssistantScreen(service: service, clock: () => fixedNow),
          ),
          onGenerateRoute: withRouter ? AppRouter.onGenerateRoute : null,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> ask(WidgetTester tester, String prompt) async {
    await tester.enterText(find.byType(TextField), prompt);
    // Le bouton d'envoi est reconstruit à partir du texte saisi : il faut
    // laisser passer une frame avant de pouvoir le toucher.
    await tester.pump();
    await tester.tap(find.byTooltip('Envoyer la question'));
    await tester.pumpAndSettle();
  }

  testWidgets('l’accueil présente les données réelles et des suggestions', (
    WidgetTester tester,
  ) async {
    await pumpAssistant(tester, service: _FakeAiService());

    expect(find.text('CampusBuddy AI'), findsOneWidget);
    expect(find.text('Analyse locale · aucune donnée envoyée'), findsOneWidget);
    expect(find.textContaining('Bonjour, $profileFirstName'), findsOneWidget);
    expect(
      find.textContaining('6 événements à venir et 4 tâches en cours'),
      findsOneWidget,
    );
    expect(find.byType(AiSuggestionChip), findsNWidgets(5));
    expect(find.text('Événements culturels'), findsOneWidget);
  });

  testWidgets('l’envoi transmet la question et le contexte réel', (
    WidgetTester tester,
  ) async {
    final _FakeAiService service = _FakeAiService(
      response: const AiResponse(
        text: 'Voici la réponse fondée sur les données.',
        suggestions: <String>['Question de suivi'],
      ),
    );
    await pumpAssistant(tester, service: service);

    await ask(tester, 'Bonjour');

    expect(service.calls, 1);
    expect(service.prompts.single, 'Bonjour');
    expect(service.contexts.single.profile.name, MockData.initialProfile.name);
    expect(service.contexts.single.events, hasLength(6));
    expect(service.contexts.single.now, fixedNow);
    expect(find.text('Bonjour'), findsOneWidget);
    expect(
      find.text('Voici la réponse fondée sur les données.'),
      findsOneWidget,
    );
    expect(find.text('Question de suivi'), findsOneWidget);
  });

  testWidgets('une suggestion est cliquable et relance la conversation', (
    WidgetTester tester,
  ) async {
    final _FakeAiService service = _FakeAiService();
    await pumpAssistant(tester, service: service);

    final Finder suggestion = find.text('Événements culturels');
    await tester.ensureVisible(suggestion);
    await tester.pumpAndSettle();
    await tester.tap(suggestion);
    await tester.pumpAndSettle();

    expect(service.calls, 1);
    expect(service.prompts.single, 'Événements culturels');
    expect(find.text('Réponse simulée.'), findsOneWidget);
  });

  testWidgets('un indicateur de génération est visible pendant l’attente', (
    WidgetTester tester,
  ) async {
    final Completer<AiResponse> completer = Completer<AiResponse>();
    final _FakeAiService service = _FakeAiService(completer: completer);
    await pumpAssistant(tester, service: service);

    await tester.enterText(find.byType(TextField), 'Question longue');
    await tester.pump();
    await tester.tap(find.byTooltip('Envoyer la question'));
    await tester.pump();

    expect(
      find.textContaining('Analyse des données CampusBuddy'),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final Finder sendButton = find.widgetWithIcon(
      IconButton,
      Icons.arrow_upward_rounded,
    );
    expect(tester.widget<IconButton>(sendButton).onPressed, isNull);

    completer.complete(const AiResponse(text: 'Analyse terminée.'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Analyse des données CampusBuddy'),
      findsNothing,
    );
    expect(find.text('Analyse terminée.'), findsOneWidget);
  });

  testWidgets('une erreur affiche un message et peut être réessayée', (
    WidgetTester tester,
  ) async {
    final _FakeAiService service = _FakeAiService(
      error: const AiServiceException('Le service IA est indisponible.'),
      response: const AiResponse(text: 'Deuxième tentative réussie.'),
    );
    await pumpAssistant(tester, service: service);

    await ask(tester, 'Bonjour');

    expect(find.text('Le service IA est indisponible.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Bonjour'), findsOneWidget);

    await tester.ensureVisible(find.text('Réessayer'));
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(service.calls, 2);
    expect(find.text('Le service IA est indisponible.'), findsNothing);
    expect(find.text('Deuxième tentative réussie.'), findsOneWidget);
    // La question n'est pas dupliquée lors d'une nouvelle tentative.
    expect(find.text('Bonjour'), findsOneWidget);
  });

  testWidgets('une réponse vide est traitée comme une erreur explicite', (
    WidgetTester tester,
  ) async {
    await pumpAssistant(
      tester,
      service: _FakeAiService(response: const AiResponse(text: '   ')),
    );

    await ask(tester, 'Bonjour');

    expect(find.textContaining('La réponse reçue est vide'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('un plan proposé n’est appliqué qu’après confirmation', (
    WidgetTester tester,
  ) async {
    final CampusDataController data = CampusDataController(
      currentUser: student,
    );
    final StudyTask task = data.tasks.first;
    final _FakeAiService service = _FakeAiService(
      response: AiResponse(
        text: 'Voici un ordre de priorité.',
        plan: AiPlan(
          summary: '1 créneau de 1 h 30.',
          items: <AiPlanItem>[
            AiPlanItem(
              task: task,
              slot: fixedSlot,
              reason: 'priorité urgente, échéance demain',
            ),
          ],
        ),
      ),
    );
    await pumpAssistant(tester, service: service, data: data);

    await ask(tester, 'Organise mes tâches');

    expect(find.text('Proposition de planning'), findsOneWidget);
    expect(find.text('1 créneau de 1 h 30.'), findsOneWidget);
    expect(
      data.tasks,
      hasLength(5),
      reason: 'Rien n’est appliqué avant accord.',
    );

    final Finder apply = find.text('Ajouter ces créneaux');
    await tester.ensureVisible(apply);
    await tester.pumpAndSettle();
    await tester.tap(apply);
    await tester.pumpAndSettle();

    expect(data.tasks, hasLength(6));
    final StudyTask created = data.tasks.first;
    expect(created.isAiPlanned, isTrue);
    expect(created.title, contains('Créneau IA'));
    expect(created.title, contains(task.title));
    expect(created.due, fixedSlot);
    expect(created.course, task.course);
    expect(find.text('Créneaux ajoutés'), findsOneWidget);
    expect(find.textContaining('ajouté au planning'), findsOneWidget);
  });

  testWidgets('un événement proposé ouvre sa fiche existante', (
    WidgetTester tester,
  ) async {
    final CampusEvent event = MockData.events.first;
    await pumpAssistant(
      tester,
      service: _FakeAiService(
        response: AiResponse(
          text: 'Voici l’événement correspondant.',
          events: <CampusEvent>[event],
        ),
      ),
      withRouter: true,
    );

    await ask(tester, 'Atelier Flutter');

    final Finder result = find.byKey(const Key('ai-event-evt-1'));
    expect(result, findsOneWidget);
    await tester.ensureVisible(result);
    await tester.pumpAndSettle();
    await tester.tap(result);
    await tester.pumpAndSettle();

    expect(find.text('À propos'), findsOneWidget);
    expect(find.text(event.title), findsWidgets);
  });

  testWidgets('le champ vide ne déclenche aucun appel au moteur', (
    WidgetTester tester,
  ) async {
    final _FakeAiService service = _FakeAiService();
    await pumpAssistant(tester, service: service);

    await tester.tap(find.byTooltip('Envoyer la question'));
    await tester.pumpAndSettle();

    expect(service.calls, 0);
  });

  testWidgets('le thème sombre reste lisible et fonctionnel', (
    WidgetTester tester,
  ) async {
    await pumpAssistant(
      tester,
      service: _FakeAiService(),
      theme: AppTheme.dark,
    );

    expect(find.text('CampusBuddy AI'), findsOneWidget);
    expect(find.textContaining('Bonjour, $profileFirstName'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('un backend configuré est annoncé dans l’en-tête', (
    WidgetTester tester,
  ) async {
    await pumpAssistant(tester, service: _FakeAiService(isRemote: true));

    expect(
      find.text('Backend IA configuré · données validées'),
      findsOneWidget,
    );
  });

  testWidgets('l’écran large s’affiche sans débordement', (
    WidgetTester tester,
  ) async {
    await pumpAssistant(
      tester,
      service: _FakeAiService(),
      physicalSize: const Size(1287, 800),
      devicePixelRatio: 1,
    );

    expect(find.text('CampusBuddy AI'), findsOneWidget);
    expect(find.textContaining('Bonjour, $profileFirstName'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
