/// Rôle d'un compte dans une session CampusBuddy.
enum UserRole { admin, teacher, student }

extension UserRoleUi on UserRole {
  String get label => switch (this) {
    UserRole.admin => 'Administration',
    UserRole.teacher => 'Enseignant',
    UserRole.student => 'Étudiant',
  };

  String get description => switch (this) {
    UserRole.admin => 'Gère les utilisateurs, les classes et les événements.',
    UserRole.teacher => 'Publie des tâches pour ses classes et ses groupes.',
    UserRole.student => 'Consulte le campus et organise son travail.',
  };

  String get storageValue => name;

  static UserRole fromStorage(String value) => switch (value) {
    'admin' => UserRole.admin,
    'teacher' => UserRole.teacher,
    'student' => UserRole.student,
    _ => throw ArgumentError('Rôle inconnu : $value'),
  };
}

/// Compte utilisateur local.
///
/// Le mot de passe en clair n'est **jamais** persisté : [password] sert
/// uniquement à préremplir les formulaires et à alimenter les jeux de
/// démonstration. La base SQLite ne contient que [passwordHash].
class UserAccount {
  const UserAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.classId,
    this.groupId,
    this.className,
    String? groupName,
    String? group,
    this.classIds = const <String>[],
    this.classNames = const <String>[],
    this.isActive = true,
    this.createdAt,
    this.password = '',
    this.passwordHash,
  }) : groupName = groupName ?? group;

  final String id;
  final String name;
  final String email;
  final UserRole role;

  /// Classe d'un étudiant.
  final String? classId;

  /// Groupe d'un étudiant.
  final String? groupId;

  /// Noms résolus par jointure pour l'affichage.
  final String? className;
  final String? groupName;

  /// Classes affectées à un enseignant (table `teacher_classes`).
  final List<String> classIds;
  final List<String> classNames;

  final bool isActive;
  final DateTime? createdAt;

  /// Mot de passe transitoire de formulaire : jamais stocké en base.
  final String password;

  /// Empreinte PBKDF2 chargée pour l'authentification.
  final String? passwordHash;

  /// Compatibilité d'affichage avec l'ancien champ `group`.
  String? get group => groupName;

  bool get isTeacher => role == UserRole.teacher;
  bool get isStudent => role == UserRole.student;
  bool get isAdmin => role == UserRole.admin;

  UserAccount copyWith({
    String? id,
    String? name,
    String? email,
    UserRole? role,
    String? classId,
    String? groupId,
    String? className,
    String? groupName,
    String? group,
    List<String>? classIds,
    List<String>? classNames,
    bool? isActive,
    DateTime? createdAt,
    String? password,
    String? passwordHash,
    bool clearClass = false,
    bool clearGroup = false,
  }) {
    return UserAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      classId: clearClass ? null : (classId ?? this.classId),
      groupId: clearGroup ? null : (groupId ?? this.groupId),
      className: clearClass ? null : (className ?? this.className),
      groupName: clearGroup ? null : (groupName ?? group ?? this.groupName),
      classIds: classIds ?? this.classIds,
      classNames: classNames ?? this.classNames,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      password: password ?? this.password,
      passwordHash: passwordHash ?? this.passwordHash,
    );
  }

  @override
  String toString() => 'UserAccount($id: $email, ${role.name})';
}
