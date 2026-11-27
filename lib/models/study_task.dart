/// Priorité d'une tâche de planning.
enum TaskPriority { low, medium, urgent }

extension TaskPriorityUi on TaskPriority {
  String get label => switch (this) {
    TaskPriority.low => 'Faible',
    TaskPriority.medium => 'Moyenne',
    TaskPriority.urgent => 'Urgente',
  };
}

/// Tâche personnelle créée depuis l'écran « Mon planning ».
class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    required this.course,
    required this.due,
    required this.priority,
    this.isDone = false,
  });

  final String id;
  final String title;
  final String course;
  final DateTime due;
  final TaskPriority priority;
  final bool isDone;

  StudyTask copyWith({
    String? id,
    String? title,
    String? course,
    DateTime? due,
    TaskPriority? priority,
    bool? isDone,
  }) {
    return StudyTask(
      id: id ?? this.id,
      title: title ?? this.title,
      course: course ?? this.course,
      due: due ?? this.due,
      priority: priority ?? this.priority,
      isDone: isDone ?? this.isDone,
    );
  }
}
