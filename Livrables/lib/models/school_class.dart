/// Classe scolaire persistée dans SQLite.
class SchoolClass {
  const SchoolClass({
    required this.id,
    required this.name,
    this.description = '',
    this.createdAt,
  });

  final String id;
  final String name;
  final String description;
  final DateTime? createdAt;

  SchoolClass copyWith({
    String? id,
    String? name,
    String? description,
    DateTime? createdAt,
  }) {
    return SchoolClass(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() => 'SchoolClass($id: $name)';
}
