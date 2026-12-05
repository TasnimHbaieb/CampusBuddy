/// Groupe d'étudiants rattaché à une classe.
class SchoolGroup {
  const SchoolGroup({
    required this.id,
    required this.name,
    required this.classId,
    this.className,
    this.createdAt,
  });

  final String id;
  final String name;
  final String classId;

  /// Nom de la classe, chargé par jointure pour l'affichage.
  final String? className;
  final DateTime? createdAt;

  SchoolGroup copyWith({
    String? id,
    String? name,
    String? classId,
    String? className,
    DateTime? createdAt,
  }) {
    return SchoolGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      classId: classId ?? this.classId,
      className: className ?? this.className,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() => 'SchoolGroup($id: $name, classe $classId)';
}
