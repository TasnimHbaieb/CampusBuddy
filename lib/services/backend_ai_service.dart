import 'dart:convert';

import 'package:campus_buddy/models/ai_message.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/services/ai_context_service.dart';
import 'package:campus_buddy/services/ai_http_client.dart';
import 'package:campus_buddy/services/ai_http_exception.dart';
import 'package:campus_buddy/services/ai_service.dart';

/// Signature injectable du client HTTP (utilisée par les tests).
typedef AiPostJson = Future<String> Function({
  required Uri uri,
  required Map<String, Object?> payload,
  required Duration timeout,
  Map<String, String> headers,
});

/// Adaptateur vers un backend LLM protégé.
///
/// Le backend reçoit uniquement les données utiles (profil sans e-mail,
/// événements, tâches, raccourcis) et doit répondre avec un JSON :
///
/// ```json
/// {
///   "message": "texte de la réponse",
///   "eventIds": ["evt-1"],
///   "suggestions": ["Question de suivi"],
///   "planSummary": "résumé facultatif",
///   "plan": [
///     {
///       "taskId": "task-1",
///       "start": "2026-12-03T18:00:00",
///       "reason": "échéance proche"
///     }
///   ]
/// }
/// ```
///
/// Les identifiants renvoyés sont revérifiés dans le contexte : un événement
/// ou une tâche inconnue est ignoré, jamais affiché.
class BackendAiService implements AiService {
  BackendAiService({
    required this.endpoint,
    this.timeout = const Duration(seconds: 20),
    AiPostJson? post,
  }) : _post = post ?? postJson;

  final Uri endpoint;
  final Duration timeout;
  final AiPostJson _post;

  @override
  bool get isRemote => true;

  @override
  Future<AiResponse> respond({
    required String prompt,
    required AiContext context,
    required List<AiMessage> history,
  }) async {
    final Map<String, Object?> payload = <String, Object?>{
      'message': prompt,
      'context': context.toBackendJson(),
      'history': history
          .where((message) => !message.isError)
          .toList()
          .reversed
          .take(8)
          .toList()
          .reversed
          .map(
            (message) => <String, Object?>{
              'role': message.isUser ? 'user' : 'assistant',
              'content': message.text,
            },
          )
          .toList(),
      'instructions':
          'Tu es CampusBuddy AI. Réponds en français uniquement avec les '
          'données du contexte. N’invente aucun événement, lieu, horaire ou '
          'tâche. Si une information manque, explique la limite. Réponds en '
          'JSON avec les clés message, eventIds, suggestions, planSummary et '
          'plan (taskId, start ISO-8601, reason).',
    };

    String body;
    try {
      body = await _post(
        uri: endpoint,
        payload: payload,
        timeout: timeout,
        headers: const <String, String>{'Accept': 'application/json'},
      );
    } on AiHttpException catch (error) {
      throw AiServiceException(error.message);
    } on Object {
      throw const AiServiceException(
        'Le service IA est momentanément indisponible.',
      );
    }

    final Map<String, Object?> json;
    try {
      final Object? decoded = jsonDecode(body);
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Objet JSON attendu.');
      }
      json = decoded;
    } on Object {
      throw const AiServiceException(
        'Le service IA a renvoyé une réponse illisible. Réessayez.',
      );
    }

    final Object? rawMessage = json['message'];
    final String message = rawMessage is String ? rawMessage.trim() : '';
    if (message.isEmpty) {
      throw const AiServiceException(
        'Le service IA a renvoyé une réponse vide. Réessayez.',
      );
    }

    final List<CampusEvent> events = _resolveEvents(json['eventIds'], context);
    final AiPlan? plan = _resolvePlan(
      json['plan'],
      json['planSummary'],
      context,
    );
    final List<String> suggestions = <String>[
      if (json['suggestions'] is List)
        ...(json['suggestions']! as List<Object?>)
            .whereType<String>()
            .map((value) => value.trim())
            .where((value) => value.isNotEmpty)
            .take(4),
    ];

    return AiResponse(
      text: message,
      events: events,
      plan: plan,
      suggestions: suggestions,
      source: AiSource.backend,
    );
  }

  List<CampusEvent> _resolveEvents(Object? rawIds, AiContext context) {
    if (rawIds is! List<Object?>) return const <CampusEvent>[];
    final List<CampusEvent> events = <CampusEvent>[];
    final Set<String> seen = <String>{};
    for (final Object? rawId in rawIds) {
      if (rawId is! String || !seen.add(rawId)) continue;
      for (final CampusEvent event in context.events) {
        if (event.id == rawId) {
          events.add(event);
          break;
        }
      }
    }
    return events;
  }

  AiPlan? _resolvePlan(Object? rawPlan, Object? rawSummary, AiContext context) {
    if (rawPlan is! List<Object?>) return null;
    final List<AiPlanItem> items = <AiPlanItem>[];
    for (final Object? rawItem in rawPlan) {
      if (rawItem is! Map<String, Object?>) continue;
      final Object? rawTaskId = rawItem['taskId'];
      final Object? rawStart = rawItem['start'];
      if (rawTaskId is! String || rawStart is! String) continue;
      final DateTime? start = DateTime.tryParse(rawStart);
      if (start == null) continue;

      StudyTask? task;
      for (final StudyTask candidate in context.tasks) {
        if (candidate.id == rawTaskId && !candidate.isDone) {
          task = candidate;
          break;
        }
      }
      if (task == null) continue;

      final Object? rawReason = rawItem['reason'];
      final String reason = rawReason is String && rawReason.trim().isNotEmpty
          ? rawReason.trim()
          : 'Créneau proposé par l’assistant.';
      items.add(AiPlanItem(task: task, slot: start, reason: reason));
    }
    if (items.isEmpty) return null;

    final String summary = rawSummary is String && rawSummary.trim().isNotEmpty
        ? rawSummary.trim()
        : '${items.length} créneau${items.length > 1 ? 'x' : ''} proposé'
              '${items.length > 1 ? 's' : ''}. Votre planning reste inchangé.';
    return AiPlan(summary: summary, items: items);
  }
}
