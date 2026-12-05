import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/study_task.dart';

/// Auteur d'un message de la conversation.
enum AiMessageRole { user, assistant }

/// Message affiché dans l'interface de conversation.
///
/// Un message assistant peut transporter des événements validés (issus de
/// [CampusEvent]), un plan de travail et des suggestions de suivi.
class AiMessage {
  const AiMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.events = const <CampusEvent>[],
    this.plan,
    this.suggestions = const <String>[],
    this.isError = false,
    this.planApplied = false,
  });

  final String id;
  final AiMessageRole role;
  final String text;
  final DateTime createdAt;
  final List<CampusEvent> events;
  final AiPlan? plan;
  final List<String> suggestions;
  final bool isError;
  final bool planApplied;

  bool get isUser => role == AiMessageRole.user;

  AiMessage copyWith({
    String? text,
    List<CampusEvent>? events,
    AiPlan? plan,
    List<String>? suggestions,
    bool? isError,
    bool? planApplied,
  }) {
    return AiMessage(
      id: id,
      role: role,
      text: text ?? this.text,
      createdAt: createdAt,
      events: events ?? this.events,
      plan: plan ?? this.plan,
      suggestions: suggestions ?? this.suggestions,
      isError: isError ?? this.isError,
      planApplied: planApplied ?? this.planApplied,
    );
  }
}

/// Proposition de planning : l'étudiant choisit explicitement de l'appliquer.
class AiPlan {
  const AiPlan({required this.summary, required this.items});

  final String summary;
  final List<AiPlanItem> items;
}

/// Créneau proposé pour une tâche existante.
class AiPlanItem {
  const AiPlanItem({
    required this.task,
    required this.slot,
    required this.reason,
  });

  final StudyTask task;
  final DateTime slot;
  final String reason;
}

/// Origine d'une réponse : moteur local ou backend configuré.
enum AiSource { local, backend }

/// Résultat normalisé renvoyé par un [AiService].
class AiResponse {
  const AiResponse({
    required this.text,
    this.events = const <CampusEvent>[],
    this.plan,
    this.suggestions = const <String>[],
    this.source = AiSource.local,
  });

  final String text;
  final List<CampusEvent> events;
  final AiPlan? plan;
  final List<String> suggestions;
  final AiSource source;

  bool get isEmpty => text.trim().isEmpty && events.isEmpty && plan == null;
}
