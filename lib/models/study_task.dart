/// Priorité d'une tâche de planning.
enum TaskPriority { low, medium, urgent }

extension TaskPriorityUi on TaskPriority {
  String get label => switch (this) {
    TaskPriority.low => 'Faible',
    TaskPriority.medium => 'Moyenne',
    TaskPriority.urgent => 'Urgente',
  };

  static TaskPriority fromStorage(String value) => switch (value) {
    'low' => TaskPriority.low,
    'medium' => TaskPriority.medium,
    'urgent' => TaskPriority.urgent,
    _ => TaskPriority.medium,
  };
}

/// Tâche personnelle d'un étudiant ou publication d'un enseignant.
class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    required this.course,
    required this.due,
    required this.priority,
    this.description = '',
    this.ownerId,
    this.studentId,
    this.classId,
    this.groupId,
    this.className,
    this.groupName,
    this.teacherName,
    this.isPublished = false,
    this.completedBy = const <String>{},
    this.isDone = false,
    this.isAiPlanned = false,
    this.createdAt,
  });

  final String id;
  final String title;
  final String course;
  final DateTime due;
  final TaskPriority priority;
  final String description;

  /// Auteur de la tâche : enseignant pour une publication, étudiant pour une
  /// tâche personnelle.
  final String? ownerId;

  /// Étudiant propriétaire d'une tâche personnelle.
  final String? studentId;

  /// Classe destinataire (publication) ou classe de l'étudiant (personnelle).
  final String? classId;

  /// Groupe destinataire ou groupe de l'étudiant. Identifiant réel en base.
  final String? groupId;

  /// Libellés résolus par jointure pour l'affichage.
  final String? className;
  final String? groupName;
  final String? teacherName;

  /// Distingue une publication d'une tâche personnelle.
  final bool isPublished;

  /// Pour une tâche publiée, l'état est propre à chaque étudiant.
  final Set<String> completedBy;

  /// État d'une tâche personnelle.
  final bool isDone;
  final bool isAiPlanned;
  final DateTime? createdAt;

  bool get isGroupTask => isPublished && groupId != null;

  String? get groupLabel => groupName ?? groupId;
  String? get classLabel => className ?? classId;

  bool isDoneFor(String userId) =>
      isPublished ? completedBy.contains(userId) : isDone;

  StudyTask copyWith({
    String? id,
    String? title,
    String? course,
    DateTime? due,
    TaskPriority? priority,
    String? description,
    String? ownerId,
    String? studentId,
    String? classId,
    String? groupId,
    String? className,
    String? groupName,
    String? teacherName,
    bool? isPublished,
    Set<String>? completedBy,
    bool? isDone,
    bool? isAiPlanned,
    DateTime? createdAt,
    bool clearGroup = false,
    bool clearClass = false,
  }) {
    return StudyTask(
      id: id ?? this.id,
      title: title ?? this.title,
      course: course ?? this.course,
      due: due ?? this.due,
      priority: priority ?? this.priority,
      description: description ?? this.description,
      ownerId: ownerId ?? this.ownerId,
      studentId: studentId ?? this.studentId,
      classId: clearClass ? null : (classId ?? this.classId),
      groupId: clearGroup ? null : (groupId ?? this.groupId),
      className: clearClass ? null : (className ?? this.className),
      groupName: clearGroup ? null : (groupName ?? this.groupName),
      teacherName: teacherName ?? this.teacherName,
      isPublished: isPublished ?? this.isPublished,
      completedBy: completedBy ?? this.completedBy,
      isDone: isDone ?? this.isDone,
      isAiPlanned: isAiPlanned ?? this.isAiPlanned,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
