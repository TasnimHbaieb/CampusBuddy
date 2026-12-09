import 'package:campus_buddy/data/database/campus_database.dart';
import 'package:campus_buddy/data/database/password_hasher.dart';
import 'package:campus_buddy/models/school_class.dart';
import 'package:campus_buddy/models/school_group.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:sqflite/sqflite.dart';

/// Toutes les lectures/écritures métier SQLite.
///
/// Les repositories ne contiennent aucune règle de droit : les autorisations
/// sont vérifiées par `PermissionService` avant d'appeler ces méthodes. Les
/// opérations composées (utilisateur + affectations, tâche + état coché) sont
/// transactionnelles.
class CampusRepository {
  CampusRepository(this.database);

  final CampusDatabase database;

  Database get _db => database.db;

  Future<bool> hasAdmin() => database.hasAdmin();

  Future<void> close() => database.close();

  // ---------------------------------------------------------------------------
  // Utilisateurs
  // ---------------------------------------------------------------------------

  Future<List<UserAccount>> users() => _queryUsers();

  Future<UserAccount?> userById(String id) async {
    final List<UserAccount> result = await _queryUsers(
      where: 'u.id = ?',
      arguments: <Object?>[id],
    );
    return result.isEmpty ? null : result.first;
  }

  Future<UserAccount?> userByEmail(String email) async {
    final List<UserAccount> result = await _queryUsers(
      where: 'LOWER(u.email) = ?',
      arguments: <Object?>[email.trim().toLowerCase()],
    );
    return result.isEmpty ? null : result.first;
  }

  Future<List<UserAccount>> _queryUsers({
    String? where,
    List<Object?>? arguments,
  }) async {
    final String clause = where == null ? '' : 'WHERE $where';
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT u.*, c.name AS class_name, g.name AS group_name
      FROM users u
      LEFT JOIN classes c ON c.id = u.class_id
      LEFT JOIN groups g ON g.id = u.group_id
      $clause
      ORDER BY u.role, u.name COLLATE NOCASE
    ''', arguments);

    final List<Map<String, Object?>> assignmentRows = await _db.rawQuery('''
      SELECT tc.teacher_id, c.id AS class_id, c.name AS class_name
      FROM teacher_classes tc
      JOIN classes c ON c.id = tc.class_id
      ORDER BY c.name COLLATE NOCASE
    ''');
    final Map<String, List<String>> idsByTeacher = <String, List<String>>{};
    final Map<String, List<String>> namesByTeacher = <String, List<String>>{};
    for (final Map<String, Object?> row in assignmentRows) {
      final String teacherId = row['teacher_id']! as String;
      idsByTeacher
          .putIfAbsent(teacherId, () => <String>[])
          .add(row['class_id']! as String);
      namesByTeacher
          .putIfAbsent(teacherId, () => <String>[])
          .add(row['class_name']! as String);
    }

    return rows
        .map(
          (Map<String, Object?> row) => _userFromRow(
            row,
            classIds: idsByTeacher[row['id']] ?? const <String>[],
            classNames: namesByTeacher[row['id']] ?? const <String>[],
          ),
        )
        .toList();
  }

  UserAccount _userFromRow(
    Map<String, Object?> row, {
    List<String> classIds = const <String>[],
    List<String> classNames = const <String>[],
  }) {
    return UserAccount(
      id: row['id']! as String,
      name: row['name']! as String,
      email: row['email']! as String,
      role: UserRoleUi.fromStorage(row['role']! as String),
      passwordHash: row['password_hash'] as String?,
      classId: row['class_id'] as String?,
      groupId: row['group_id'] as String?,
      className: row['class_name'] as String?,
      groupName: row['group_name'] as String?,
      classIds: classIds,
      classNames: classNames,
      isActive: _boolValue(row['is_active']),
      createdAt: _dateValue(row['created_at']),
    );
  }

  /// Crée le tout premier administrateur. Échoue si un admin existe déjà.
  Future<void> createFirstAdmin({
    required String name,
    required String email,
    required String password,
  }) async {
    await _db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> rows = await txn.rawQuery(
        "SELECT COUNT(*) AS total FROM users WHERE role = 'admin'",
      );
      if (_intValue(rows.first['total']) > 0) {
        throw StateError('Un administrateur existe déjà.');
      }
      await txn.insert('users', <String, Object?>{
        'id': 'user-admin',
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password_hash': PasswordHasher.hash(password),
        'role': 'admin',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<void> insertUser(UserAccount user, {required String password}) async {
    await _db.transaction((Transaction txn) async {
      await txn.insert('users', <String, Object?>{
        'id': user.id,
        'password_hash': PasswordHasher.hash(password),
        'created_at': (user.createdAt ?? DateTime.now()).toIso8601String(),
        ..._userValues(user),
      });
      if (user.role == UserRole.teacher) {
        await _replaceTeacherClasses(txn, user.id, user.classIds);
      }
    });
  }

  Future<void> updateUser(UserAccount user, {String? newPassword}) async {
    await _db.transaction((Transaction txn) async {
      final Map<String, Object?> values = _userValues(user);
      if (newPassword != null && newPassword.isNotEmpty) {
        values['password_hash'] = PasswordHasher.hash(newPassword);
      }
      await txn.update(
        'users',
        values,
        where: 'id = ?',
        whereArgs: <Object?>[user.id],
      );
      await _replaceTeacherClasses(
        txn,
        user.id,
        user.role == UserRole.teacher ? user.classIds : const <String>[],
      );
    });
  }

  /// Colonnes modifiables d'un compte, hors identifiant et mot de passe.
  Map<String, Object?> _userValues(UserAccount user) {
    return <String, Object?>{
      'name': user.name.trim(),
      'email': user.email.trim().toLowerCase(),
      'role': user.role.storageValue,
      'class_id': user.role == UserRole.student ? user.classId : null,
      'group_id': user.role == UserRole.student ? user.groupId : null,
      'is_active': user.isActive ? 1 : 0,
    };
  }

  Future<void> _replaceTeacherClasses(
    Transaction txn,
    String teacherId,
    Iterable<String> classIds,
  ) async {
    await txn.delete(
      'teacher_classes',
      where: 'teacher_id = ?',
      whereArgs: <Object?>[teacherId],
    );
    for (final String classId in classIds.toSet()) {
      await txn.insert('teacher_classes', <String, Object?>{
        'teacher_id': teacherId,
        'class_id': classId,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> setUserActive(String userId, bool isActive) async {
    await _db.update(
      'users',
      <String, Object?>{'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object?>[userId],
    );
  }

  Future<void> resetPassword(String userId, String password) async {
    await _db.update(
      'users',
      <String, Object?>{'password_hash': PasswordHasher.hash(password)},
      where: 'id = ?',
      whereArgs: <Object?>[userId],
    );
  }

  Future<void> deleteUser(String userId) async {
    await _db.transaction((Transaction txn) async {
      // Les tâches de l'auteur disparaissent avec lui : aucune publication
      // orpheline ne doit rester visible par les étudiants.
      await txn.delete(
        'tasks',
        where: 'owner_id = ?',
        whereArgs: <Object?>[userId],
      );
      await txn.delete('users', where: 'id = ?', whereArgs: <Object?>[userId]);
    });
  }

  Future<void> setTeacherClasses(
    String teacherId,
    Iterable<String> classIds,
  ) async {
    await _db.transaction(
      (Transaction txn) => _replaceTeacherClasses(txn, teacherId, classIds),
    );
  }

  // ---------------------------------------------------------------------------
  // Classes et groupes
  // ---------------------------------------------------------------------------

  Future<List<SchoolClass>> classes() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'classes',
      orderBy: 'name COLLATE NOCASE',
    );
    return rows
        .map(
          (Map<String, Object?> row) => SchoolClass(
            id: row['id']! as String,
            name: row['name']! as String,
            description: row['description'] as String? ?? '',
            createdAt: _dateValue(row['created_at']),
          ),
        )
        .toList();
  }

  Future<void> insertClass(SchoolClass schoolClass) async {
    await _db.insert('classes', <String, Object?>{
      'id': schoolClass.id,
      'name': schoolClass.name.trim(),
      'description': schoolClass.description.trim(),
      'created_at': (schoolClass.createdAt ?? DateTime.now()).toIso8601String(),
    });
  }

  Future<void> updateClass(SchoolClass schoolClass) async {
    await _db.update(
      'classes',
      <String, Object?>{
        'name': schoolClass.name.trim(),
        'description': schoolClass.description.trim(),
      },
      where: 'id = ?',
      whereArgs: <Object?>[schoolClass.id],
    );
  }

  Future<void> deleteClass(String classId) async {
    await _db.delete('classes', where: 'id = ?', whereArgs: <Object?>[classId]);
  }

  Future<List<SchoolGroup>> groups() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT g.*, c.name AS class_name
      FROM groups g
      JOIN classes c ON c.id = g.class_id
      ORDER BY c.name COLLATE NOCASE, g.name COLLATE NOCASE
    ''');
    return rows
        .map(
          (Map<String, Object?> row) => SchoolGroup(
            id: row['id']! as String,
            name: row['name']! as String,
            classId: row['class_id']! as String,
            className: row['class_name'] as String?,
            createdAt: _dateValue(row['created_at']),
          ),
        )
        .toList();
  }

  Future<void> insertGroup(SchoolGroup group) async {
    await _db.insert('groups', <String, Object?>{
      'id': group.id,
      'name': group.name.trim(),
      'class_id': group.classId,
      'created_at': (group.createdAt ?? DateTime.now()).toIso8601String(),
    });
  }

  Future<void> updateGroup(SchoolGroup group) async {
    await _db.update(
      'groups',
      <String, Object?>{'name': group.name.trim(), 'class_id': group.classId},
      where: 'id = ?',
      whereArgs: <Object?>[group.id],
    );
  }

  Future<void> deleteGroup(String groupId) async {
    await _db.delete('groups', where: 'id = ?', whereArgs: <Object?>[groupId]);
  }

  // ---------------------------------------------------------------------------
  // Tâches
  // ---------------------------------------------------------------------------

  Future<List<StudyTask>> tasks() => _queryTasks();

  /// Tâches réellement visibles par [user], filtrées en SQL.
  ///
  /// La règle est volontairement répétée ici, en plus de `PermissionService` :
  /// même si un écran oubliait un filtre, la requête ne renvoie pas les tâches
  /// d'une autre classe ou d'un autre groupe.
  Future<List<StudyTask>> tasksFor(UserAccount user) async {
    switch (user.role) {
      case UserRole.admin:
        return _queryTasks();
      case UserRole.teacher:
        return _queryTasks(
          where: 't.is_published = 1 AND t.owner_id = ?',
          arguments: <Object?>[user.id],
        );
      case UserRole.student:
        return _queryTasks(
          where: '''
            ((t.is_published = 0 AND t.owner_id = ?)
             OR (t.is_published = 1 AND (
               (t.group_id IS NOT NULL AND t.group_id = ?)
               OR (t.group_id IS NULL AND t.class_id = ?)
             )))
          ''',
          arguments: <Object?>[user.id, user.groupId, user.classId],
        );
    }
  }

  Future<List<StudyTask>> _queryTasks({
    String? where,
    List<Object?>? arguments,
  }) async {
    final String clause = where == null ? '' : 'WHERE $where';
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT t.*, c.name AS class_name, g.name AS group_name,
             owner.name AS teacher_name
      FROM tasks t
      LEFT JOIN classes c ON c.id = t.class_id
      LEFT JOIN groups g ON g.id = t.group_id
      LEFT JOIN users owner ON owner.id = t.owner_id
      $clause
      ORDER BY t.is_published DESC, t.due_at ASC
    ''', arguments);

    final List<Map<String, Object?>> completionRows = await _db.query(
      'task_completions',
      columns: <String>['task_id', 'student_id'],
    );
    final Map<String, Set<String>> completions = <String, Set<String>>{};
    for (final Map<String, Object?> row in completionRows) {
      completions
          .putIfAbsent(row['task_id']! as String, () => <String>{})
          .add(row['student_id']! as String);
    }

    return rows
        .map(
          (Map<String, Object?> row) => StudyTask(
            id: row['id']! as String,
            title: row['title']! as String,
            course: row['course']! as String,
            description: row['description'] as String? ?? '',
            due: _dateValue(row['due_at']) ?? DateTime.now(),
            priority: TaskPriorityUi.fromStorage(row['priority']! as String),
            ownerId: row['owner_id'] as String?,
            studentId: row['student_id'] as String?,
            classId: row['class_id'] as String?,
            groupId: row['group_id'] as String?,
            className: row['class_name'] as String?,
            groupName: row['group_name'] as String?,
            teacherName: row['teacher_name'] as String?,
            isPublished: _boolValue(row['is_published']),
            completedBy: completions[row['id']] ?? const <String>{},
            isDone: _boolValue(row['is_done']),
            isAiPlanned: _boolValue(row['is_ai_planned']),
            createdAt: _dateValue(row['created_at']),
          ),
        )
        .toList();
  }

  Future<void> insertTask(StudyTask task) async {
    await _db.transaction((Transaction txn) async {
      await txn.insert('tasks', _taskValues(task));
      for (final String studentId in task.completedBy) {
        await txn.insert('task_completions', <String, Object?>{
          'task_id': task.id,
          'student_id': studentId,
          'completed_at': DateTime.now().toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }

  Future<void> updateTask(StudyTask task) async {
    await _db.update(
      'tasks',
      _taskValues(task)..remove('id'),
      where: 'id = ?',
      whereArgs: <Object?>[task.id],
    );
  }

  Map<String, Object?> _taskValues(StudyTask task) {
    return <String, Object?>{
      'id': task.id,
      'title': task.title.trim(),
      'course': task.course.trim(),
      'description': task.description.trim(),
      'due_at': task.due.toIso8601String(),
      'priority': task.priority.name,
      'owner_id': task.ownerId,
      'student_id': task.studentId ?? (task.isPublished ? null : task.ownerId),
      'class_id': task.classId,
      'group_id': task.groupId,
      'is_published': task.isPublished ? 1 : 0,
      'is_done': task.isDone ? 1 : 0,
      'is_ai_planned': task.isAiPlanned ? 1 : 0,
      'created_at': (task.createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  Future<void> deleteTask(String taskId) async {
    await _db.delete('tasks', where: 'id = ?', whereArgs: <Object?>[taskId]);
  }

  Future<void> setPersonalDone(String taskId, bool isDone) async {
    await _db.update(
      'tasks',
      <String, Object?>{'is_done': isDone ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object?>[taskId],
    );
  }

  /// Identifiants des publications déjà consultées par [userId].
  Future<Set<String>> readTaskIds(String userId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'task_reads',
      columns: <String>['task_id'],
      where: 'user_id = ?',
      whereArgs: <Object?>[userId],
    );
    return rows
        .map((Map<String, Object?> row) => row['task_id']! as String)
        .toSet();
  }

  /// Marque une ou plusieurs publications comme lues pour [userId].
  Future<void> markTasksRead(String userId, Iterable<String> taskIds) async {
    final List<String> unique = taskIds.toSet().toList();
    if (unique.isEmpty) return;
    final String now = DateTime.now().toIso8601String();
    await _db.transaction((Transaction txn) async {
      for (final String taskId in unique) {
        await txn.insert('task_reads', <String, Object?>{
          'task_id': taskId,
          'user_id': userId,
          'read_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<void> setCompletion(
    String taskId,
    String studentId, {
    required bool isDone,
  }) async {
    if (!isDone) {
      await _db.delete(
        'task_completions',
        where: 'task_id = ? AND student_id = ?',
        whereArgs: <Object?>[taskId, studentId],
      );
      return;
    }
    await _db.insert('task_completions', <String, Object?>{
      'task_id': taskId,
      'student_id': studentId,
      'completed_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Statistiques réelles calculées par SQLite pour le tableau de bord.
  Future<Map<String, int>> statistics() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT
        (SELECT COUNT(*) FROM users) AS users,
        (SELECT COUNT(*) FROM users WHERE role = 'admin') AS admins,
        (SELECT COUNT(*) FROM users WHERE role = 'teacher') AS teachers,
        (SELECT COUNT(*) FROM users WHERE role = 'student') AS students,
        (SELECT COUNT(*) FROM users WHERE is_active = 1) AS active_users,
        (SELECT COUNT(*) FROM classes) AS classes,
        (SELECT COUNT(*) FROM groups) AS groups,
        (SELECT COUNT(*) FROM tasks) AS tasks,
        (SELECT COUNT(*) FROM tasks WHERE is_published = 1) AS published_tasks,
        (SELECT COUNT(*) FROM tasks WHERE is_published = 0) AS personal_tasks,
        (SELECT COUNT(*) FROM task_completions) AS completions
    ''');
    final Map<String, Object?> row = rows.first;
    return <String, int>{
      for (final MapEntry<String, Object?> entry in row.entries)
        entry.key: _intValue(entry.value),
    };
  }

  static bool _boolValue(Object? value) {
    if (value is bool) return value;
    return _intValue(value) != 0;
  }

  static int _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  static DateTime? _dateValue(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse('$value');
  }
}
