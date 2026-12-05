import 'dart:convert';

import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/ai_message.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/services/ai_context_service.dart';
import 'package:campus_buddy/services/ai_http_exception.dart';
import 'package:campus_buddy/services/ai_service.dart';
import 'package:campus_buddy/services/backend_ai_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 2, 10);
  final AiContext context = AiContext(
    profile: MockData.initialProfile,
    events: List<CampusEvent>.of(MockData.events),
    tasks: List.of(MockData.tasks),
    quickActions: MockData.quickActions,
    now: now,
  );

  AiMessage message(int index, {bool user = true}) => AiMessage(
    id: 'm-$index',
    role: user ? AiMessageRole.user : AiMessageRole.assistant,
    text: 'message $index',
    createdAt: now,
  );

  test('n’envoie jamais l’adresse e-mail au backend', () async {
    Map<String, Object?>? captured;
    final BackendAiService service = BackendAiService(
      endpoint: Uri.parse('https://exemple.fr/api/chat'),
      post:
          ({
            required Uri uri,
            required Map<String, Object?> payload,
            required Duration timeout,
            Map<String, String> headers = const <String, String>{},
          }) async {
            captured = payload;
            expect(uri, Uri.parse('https://exemple.fr/api/chat'));
            expect(timeout, const Duration(seconds: 20));
            expect(headers['Accept'], 'application/json');
            return jsonEncode(<String, Object?>{'message': 'Réponse de test.'});
          },
    );

    await service.respond(
      prompt: 'Bonjour',
      context: context,
      history: const <AiMessage>[],
    );

    final Map<String, Object?> payload =
        captured!['context']! as Map<String, Object?>;
    final Map<String, Object?> profile =
        payload['profile']! as Map<String, Object?>;
    expect(profile.containsKey('email'), isFalse);
    expect(profile['level'], 'Licence 3');
    expect(profile['interests'], MockData.initialProfile.interests);
    expect(payload['now'], now.toIso8601String());
    expect(payload['events'], isA<List<Object?>>());
    expect(payload['tasks'], isA<List<Object?>>());
    expect(payload['quickActions'], isA<List<Object?>>());
    expect(captured!['instructions'], isA<String>());
    expect(captured!['instructions'], contains('N’invente aucun événement'));
  });

  test('limite l’historique aux huit messages les plus récents', () async {
    Map<String, Object?>? captured;
    final BackendAiService service = BackendAiService(
      endpoint: Uri.parse('https://exemple.fr/api/chat'),
      post:
          ({
            required Uri uri,
            required Map<String, Object?> payload,
            required Duration timeout,
            Map<String, String> headers = const <String, String>{},
          }) async {
            captured = payload;
            return jsonEncode(<String, Object?>{'message': 'OK'});
          },
    );

    await service.respond(
      prompt: 'Question',
      context: context,
      history: <AiMessage>[for (int i = 0; i < 12; i++) message(i)],
    );

    final List<Object?> history = captured!['history']! as List<Object?>;
    expect(history, hasLength(8));
    expect((history.first as Map<String, Object?>)['content'], 'message 4');
    expect((history.last as Map<String, Object?>)['content'], 'message 11');
  });

  test('résout uniquement les identifiants connus du contexte', () async {
    final BackendAiService service = BackendAiService(
      endpoint: Uri.parse('https://exemple.fr/api/chat'),
      post:
          ({
            required Uri uri,
            required Map<String, Object?> payload,
            required Duration timeout,
            Map<String, String> headers = const <String, String>{},
          }) async => jsonEncode(<String, Object?>{
            'message': 'Voici deux événements.',
            'eventIds': <Object?>['evt-1', 'evt-inconnu', 'evt-1', 42],
            'suggestions': <Object?>[
              ' Voir le planning ',
              '',
              7,
              'En savoir plus',
            ],
            'planSummary': 'Un créneau proposé.',
            'plan': <Object?>[
              <String, Object?>{
                'taskId': 'task-1',
                'start': '2026-12-03T18:00:00',
                'reason': 'Échéance proche.',
              },
              <String, Object?>{
                'taskId': 'task-2',
                'start': '2026-12-03T19:30:00',
                'reason': 'Tâche déjà terminée.',
              },
              <String, Object?>{
                'taskId': 'task-inconnue',
                'start': '2026-12-03T21:00:00',
                'reason': 'Inconnue.',
              },
              <String, Object?>{
                'taskId': 'task-3',
                'start': 'date-invalide',
                'reason': 'Date invalide.',
              },
            ],
          }),
    );

    final AiResponse response = await service.respond(
      prompt: 'Mes événements',
      context: context,
      history: const <AiMessage>[],
    );

    expect(response.source, AiSource.backend);
    expect(response.events, hasLength(1));
    expect(response.events.single.id, 'evt-1');
    expect(response.suggestions, <String>[
      'Voir le planning',
      'En savoir plus',
    ]);
    expect(response.plan, isNotNull);
    expect(response.plan!.summary, 'Un créneau proposé.');
    expect(response.plan!.items, hasLength(1));
    expect(response.plan!.items.single.task.id, 'task-1');
    expect(response.plan!.items.single.slot, DateTime(2026, 12, 3, 18));
    expect(response.plan!.items.single.reason, 'Échéance proche.');
  });

  test('ignore un plan entièrement invalide', () async {
    final BackendAiService service = BackendAiService(
      endpoint: Uri.parse('https://exemple.fr/api/chat'),
      post:
          ({
            required Uri uri,
            required Map<String, Object?> payload,
            required Duration timeout,
            Map<String, String> headers = const <String, String>{},
          }) async => jsonEncode(<String, Object?>{
            'message': 'Réponse sans plan exploitable.',
            'plan': <Object?>[
              <String, Object?>{
                'taskId': 'task-2',
                'start': '2026-12-03T18:00',
              },
            ],
          }),
    );

    final AiResponse response = await service.respond(
      prompt: 'Organise mes tâches',
      context: context,
      history: const <AiMessage>[],
    );

    expect(response.plan, isNull);
    expect(response.events, isEmpty);
  });

  test('signale une réponse JSON illisible', () async {
    final BackendAiService service = BackendAiService(
      endpoint: Uri.parse('https://exemple.fr/api/chat'),
      post: ({
        required Uri uri,
        required Map<String, Object?> payload,
        required Duration timeout,
        Map<String, String> headers = const <String, String>{},
      }) async => 'ceci n’est pas du JSON',
    );

    expect(
      () => service.respond(
        prompt: 'Bonjour',
        context: context,
        history: const <AiMessage>[],
      ),
      throwsA(
        isA<AiServiceException>().having(
          (AiServiceException error) => error.message,
          'message',
          contains('illisible'),
        ),
      ),
    );
  });

  test('signale une réponse vide et un message hors objet JSON', () async {
    Future<AiResponse> respondWith(String body) {
      final BackendAiService service = BackendAiService(
        endpoint: Uri.parse('https://exemple.fr/api/chat'),
        post: ({
          required Uri uri,
          required Map<String, Object?> payload,
          required Duration timeout,
          Map<String, String> headers = const <String, String>{},
        }) async => body,
      );
      return service.respond(
        prompt: 'Bonjour',
        context: context,
        history: const <AiMessage>[],
      );
    }

    expect(
      () => respondWith(jsonEncode(<String, Object?>{'message': '   '})),
      throwsA(
        isA<AiServiceException>().having(
          (AiServiceException error) => error.message,
          'message',
          contains('vide'),
        ),
      ),
    );
    expect(
      () => respondWith(jsonEncode(<Object?>['pas', 'un', 'objet'])),
      throwsA(isA<AiServiceException>()),
    );
  });

  test('traduit une erreur réseau en message utilisateur', () async {
    final BackendAiService service = BackendAiService(
      endpoint: Uri.parse('https://exemple.fr/api/chat'),
      post:
          ({
            required Uri uri,
            required Map<String, Object?> payload,
            required Duration timeout,
            Map<String, String> headers = const <String, String>{},
          }) => throw const AiHttpException(
            'Le service IA met trop de temps à répondre. Réessayez dans un instant.',
          ),
    );

    expect(
      () => service.respond(
        prompt: 'Bonjour',
        context: context,
        history: const <AiMessage>[],
      ),
      throwsA(
        isA<AiServiceException>().having(
          (AiServiceException error) => error.message,
          'message',
          contains('trop de temps'),
        ),
      ),
    );
  });

  test(
    'masque une exception inattendue derrière un message générique',
    () async {
      final BackendAiService service = BackendAiService(
        endpoint: Uri.parse('https://exemple.fr/api/chat'),
        post: ({
          required Uri uri,
          required Map<String, Object?> payload,
          required Duration timeout,
          Map<String, String> headers = const <String, String>{},
        }) => throw StateError('détail interne à ne pas afficher'),
      );

      expect(
        () => service.respond(
          prompt: 'Bonjour',
          context: context,
          history: const <AiMessage>[],
        ),
        throwsA(
          isA<AiServiceException>().having(
            (AiServiceException error) => error.message,
            'message',
            isNot(contains('détail interne')),
          ),
        ),
      );
    },
  );
}
