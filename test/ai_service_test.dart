import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/ai_message.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_category.dart';
import 'package:campus_buddy/services/ai_context_service.dart';
import 'package:campus_buddy/services/local_ai_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 2, 10);
  final LocalAiService service = LocalAiService(latency: Duration.zero);

  AiContext buildContext({
    List<CampusEvent>? events,
    List<dynamic>? tasks,
    List<String>? interests,
  }) {
    return AiContext(
      profile: MockData.initialProfile.copyWith(
        interests: interests ?? MockData.initialProfile.interests,
      ),
      events: events ?? List<CampusEvent>.of(MockData.events),
      tasks: tasks?.cast() ?? List.of(MockData.tasks),
      quickActions: MockData.quickActions,
      now: now,
    );
  }

  Future<AiResponse> ask(String prompt, {AiContext? context}) {
    return service.respond(
      prompt: prompt,
      context: context ?? buildContext(),
      history: const <AiMessage>[],
    );
  }

  group('Recherche d’événements', () {
    test('filtre les événements culturels', () async {
      final AiResponse response = await ask(
        'Quels événements culturels sont disponibles ?',
      );

      expect(response.events, hasLength(1));
      expect(response.events.single.id, 'evt-3');
      expect(response.events.single.category, EventCategory.culture);
      expect(response.text, contains('Journées culturelles de l’ESC Sfax'));
    });

    test('combine catégorie technologique et période cette semaine', () async {
      final AiResponse response = await ask(
        'Trouve-moi des événements technologiques intéressants pour cette '
        'semaine.',
      );

      expect(response.events, hasLength(1));
      expect(response.events.single.id, 'evt-1');
      expect(
        response.events.every(
          (CampusEvent event) =>
              event.start.isAfter(now.subtract(const Duration(seconds: 1))) &&
              event.start.isBefore(now.add(const Duration(days: 7))),
        ),
        isTrue,
      );
      expect(response.text, contains('cette semaine'));
    });

    test('trouve un événement par mot-clé sans inventer de données', () async {
      final AiContext context = buildContext();
      final AiResponse response = await ask(
        'Quels événements parlent d’intelligence artificielle ?',
        context: context,
      );

      expect(response.events, isNotEmpty);
      for (final CampusEvent event in response.events) {
        expect(
          context.events.any((CampusEvent known) => known.id == event.id),
          isTrue,
        );
      }
    });

    test('filtre les favoris', () async {
      final AiResponse response = await ask('Mes événements favoris');
      expect(response.events, hasLength(1));
      expect(response.events.single.id, 'evt-1');
      expect(response.events.single.isFavorite, isTrue);
    });

    test('explique une absence de résultat sans inventer', () async {
      final AiResponse response = await ask(
        'Quels événements de natation sont prévus demain ?',
      );

      expect(response.events, isEmpty);
      expect(response.text, contains('Je n’ai trouvé aucun événement'));
      expect(response.suggestions, isNotEmpty);
    });
  });

  group('Centres d’intérêt', () {
    test('utilise les intérêts enregistrés dans le profil', () async {
      final AiResponse response = await ask(
        'Quels événements correspondent à mes centres d’intérêt ?',
        context: buildContext(interests: <String>['Projets']),
      );

      expect(response.events, isNotEmpty);
      expect(
        response.events.every(
          (CampusEvent event) => event.category == EventCategory.study,
        ),
        isTrue,
      );
      expect(response.text, contains('Projets'));
    });

    test('gère un profil sans intérêt en restant honnête', () async {
      final AiResponse response = await ask(
        'Quels événements sont intéressants pour moi ?',
        context: buildContext(interests: <String>[]),
      );

      // Sans intérêt, le moteur retombe sur les événements à venir.
      expect(response.events, isNotEmpty);
      expect(response.text, contains('aucun centre d’intérêt enregistré'));
    });
  });

  group('Planning intelligent', () {
    test('recommande la tâche la plus urgente en premier', () async {
      final AiResponse response = await ask(
        'Quelle tâche devrais-je terminer en premier ?',
      );

      expect(response.plan, isNotNull);
      expect(response.plan!.items, isNotEmpty);
      expect(response.plan!.items.first.task.id, 'task-1');
      expect(response.text, contains('Rendre le rapport d’analyse financière'));
    });

    test('ne propose que les tâches de la semaine demandée', () async {
      final AiResponse response = await ask(
        'Aide-moi à organiser mes tâches de cette semaine.',
      );

      expect(response.plan, isNotNull);
      final Set<String> ids = response.plan!.items
          .map((AiPlanItem item) => item.task.id)
          .toSet();
      expect(ids, <String>{'task-1', 'task-3'});
      for (final AiPlanItem item in response.plan!.items) {
        expect(item.slot.isAfter(now), isTrue);
        expect(
          item.slot.isBefore(item.task.due.add(const Duration(minutes: 1))),
          isTrue,
        );
      }
    });

    test('signale un planning vide sans erreur', () async {
      final AiResponse response = await ask(
        'Organise mes tâches',
        context: buildContext(tasks: <dynamic>[]),
      );

      expect(response.plan, isNull);
      expect(response.text, contains('aucune tâche'));
    });
  });

  group('Services et limites', () {
    test('liste les raccourcis réellement disponibles', () async {
      final AiResponse response = await ask(
        'Quels services sont disponibles sur le campus ?',
      );

      expect(response.text, contains('ESC Sfax'));
      expect(response.text, contains('Bibliothèque'));
      expect(response.text, contains('Scolarité'));
      expect(response.text, contains('Stages & emploi'));
    });

    test('salue l’étudiant avec son prénom', () async {
      final String firstName = MockData.initialProfile.name.split(' ').first;
      final AiResponse response = await ask('Bonjour');
      expect(response.text, contains('Bonjour $firstName'));
    });

    test('explique clairement une question hors périmètre', () async {
      final AiResponse response = await ask('Quelle est la météo sur Mars ?');

      expect(response.events, isEmpty);
      expect(response.plan, isNull);
      expect(response.text, contains('pas trouvé de réponse fiable'));
      expect(response.suggestions, isNotEmpty);
    });

    test('reste robuste avec des données vides', () async {
      final AiContext empty = buildContext(
        events: <CampusEvent>[],
        tasks: <dynamic>[],
      );

      final AiResponse events = await ask(
        'Quels événements culturels ?',
        context: empty,
      );
      final AiResponse planning = await ask(
        'Organise mes tâches',
        context: empty,
      );

      expect(events.events, isEmpty);
      expect(events.text, contains('aucun événement'));
      expect(planning.plan, isNull);
      expect(planning.text, contains('aucune tâche'));
    });
  });
}
