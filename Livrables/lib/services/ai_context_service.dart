import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_category.dart';
import 'package:campus_buddy/models/student_profile.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';

/// Instantané des données CampusBuddy transmis au moteur IA.
///
/// L'instantané est construit au moment de l'envoi : l'assistant travaille
/// toujours sur les données réellement visibles par le compte connecté.
class AiContext {
  const AiContext({
    required this.profile,
    required this.events,
    required this.tasks,
    required this.quickActions,
    required this.now,
    this.userId = '',
  });

  final StudentProfile profile;
  final List<CampusEvent> events;
  final List<StudyTask> tasks;
  final List<QuickAction> quickActions;
  final DateTime now;
  final String userId;

  List<CampusEvent> get upcomingEvents {
    final List<CampusEvent> upcoming =
        events.where((CampusEvent event) => !event.start.isBefore(now)).toList()
          ..sort((CampusEvent a, CampusEvent b) => a.start.compareTo(b.start));
    return upcoming;
  }

  List<StudyTask> get pendingTasks {
    final List<StudyTask> pending =
        tasks.where((StudyTask task) => !task.isDoneFor(userId)).toList()
          ..sort((StudyTask a, StudyTask b) => a.due.compareTo(b.due));
    return pending;
  }

  Map<EventCategory, int> get eventsByCategory {
    final Map<EventCategory, int> counts = <EventCategory, int>{
      for (final EventCategory category in EventCategory.values) category: 0,
    };
    for (final CampusEvent event in events) {
      counts[event.category] = (counts[event.category] ?? 0) + 1;
    }
    return counts;
  }

  /// Charge utile envoyée à un éventuel backend : aucune adresse e-mail ni
  /// identifiant sensible n'est transmis.
  Map<String, Object?> toBackendJson() {
    return <String, Object?>{
      'now': now.toIso8601String(),
      'profile': <String, Object?>{
        'level': profile.level,
        'interests': profile.interests,
      },
      'events': events
          .map(
            (CampusEvent event) => <String, Object?>{
              'id': event.id,
              'title': event.title,
              'category': event.category.name,
              'start': event.start.toIso8601String(),
              'location': event.location,
              'description': event.description,
              'tags': event.tags,
            },
          )
          .toList(),
      'tasks': tasks
          .map(
            (StudyTask task) => <String, Object?>{
              'id': task.id,
              'title': task.title,
              'course': task.course,
              'due': task.due.toIso8601String(),
              'priority': task.priority.name,
              'isDone': task.isDoneFor(userId),
              'isPublished': task.isPublished,
              'group': task.groupId,
            },
          )
          .toList(),
      'quickActions': quickActions
          .map(
            (QuickAction action) => <String, Object?>{
              'label': action.label,
              'url': action.url,
            },
          )
          .toList(),
    };
  }
}

/// Prépare le contexte IA à partir de l'état partagé de l'application.
abstract final class AiContextService {
  static AiContext fromController(
    CampusDataController controller, {
    DateTime? now,
  }) {
    final UserAccount? user = controller.currentUser;
    final StudentProfile profile = user == null || user.role == UserRole.student
        ? controller.profile
        : controller.profile.copyWith(name: user.name, email: user.email);
    return AiContext(
      profile: profile,
      events: controller.visibleEvents,
      tasks: controller.visibleTasks,
      quickActions: MockData.quickActions,
      now: now ?? DateTime.now(),
      userId: user?.id ?? '',
    );
  }
}
