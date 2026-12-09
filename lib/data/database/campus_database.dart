import 'dart:io';

import 'package:campus_buddy/data/database/password_hasher.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Accès bas niveau à la base SQLite locale commune aux trois espaces.
///
/// Une seule base est ouverte pour toute l'application. Le schéma est versionné
/// et [onUpgrade] centralise les migrations. Les écritures métier passent par
/// des transactions dans les repositories.
class CampusDatabase {
  CampusDatabase._(this.db);

  static const int schemaVersion = 2;
  static const String fileName = 'campus_buddy.db';

  final Database db;

  /// Ouvre (et crée si nécessaire) la base locale.
  ///
  /// [path] accepte [inMemoryDatabasePath] pour les tests. Sur Windows, Linux et
  /// macOS, le moteur FFI est utilisé ; sur mobile, l'implémentation native de
  /// `sqflite`.
  static Future<CampusDatabase> open({
    String? path,
    bool seedDemoData = true,
  }) async {
    final bool isDesktop =
        !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);
    final DatabaseFactory factory;
    if (isDesktop || path == inMemoryDatabasePath) {
      sqfliteFfiInit();
      factory = databaseFactoryFfi;
    } else {
      factory = databaseFactory;
    }

    final String databasePath =
        path ?? p.join(await factory.getDatabasesPath(), fileName);

    final Database database = await factory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (Database db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (Database db, int version) async {
          await _createSchema(db);
          if (seedDemoData) await _seedDemoData(db);
        },
        onUpgrade: _onUpgrade,
      ),
    );
    return CampusDatabase._(database);
  }

  /// `true` dès qu'un administrateur existe. Le premier administrateur est créé
  /// une seule fois via l'écran d'initialisation, jamais par un mot de passe
  /// codé en dur.
  Future<bool> hasAdmin() async {
    final List<Map<String, Object?>> rows = await db.rawQuery(
      "SELECT COUNT(*) AS total FROM users WHERE role = 'admin'",
    );
    return _intValue(rows.first['total']) > 0;
  }

  Future<void> close() => db.close();

  static Future<void> _createSchema(Database db) async {
    final Batch batch = db.batch();
    batch.execute('''
      CREATE TABLE classes (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE COLLATE NOCASE,
        description TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )
    ''');
    batch.execute('''
      CREATE TABLE groups (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        class_id TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE,
        UNIQUE (class_id, name)
      )
    ''');
    batch.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE COLLATE NOCASE,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL CHECK (role IN ('admin', 'teacher', 'student')),
        class_id TEXT,
        group_id TEXT,
        is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
        created_at TEXT NOT NULL,
        FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE SET NULL,
        FOREIGN KEY (group_id) REFERENCES groups(id) ON DELETE SET NULL
      )
    ''');
    batch.execute('''
      CREATE TABLE teacher_classes (
        teacher_id TEXT NOT NULL,
        class_id TEXT NOT NULL,
        PRIMARY KEY (teacher_id, class_id),
        FOREIGN KEY (teacher_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE
      )
    ''');
    batch.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        course TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        due_at TEXT NOT NULL,
        priority TEXT NOT NULL CHECK (priority IN ('low', 'medium', 'urgent')),
        owner_id TEXT,
        student_id TEXT,
        class_id TEXT,
        group_id TEXT,
        is_published INTEGER NOT NULL DEFAULT 0 CHECK (is_published IN (0, 1)),
        is_done INTEGER NOT NULL DEFAULT 0 CHECK (is_done IN (0, 1)),
        is_ai_planned INTEGER NOT NULL DEFAULT 0 CHECK (is_ai_planned IN (0, 1)),
        created_at TEXT NOT NULL,
        FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE SET NULL,
        FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE SET NULL,
        FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE SET NULL,
        FOREIGN KEY (group_id) REFERENCES groups(id) ON DELETE SET NULL
      )
    ''');
    batch.execute('''
      CREATE TABLE task_completions (
        task_id TEXT NOT NULL,
        student_id TEXT NOT NULL,
        completed_at TEXT NOT NULL,
        PRIMARY KEY (task_id, student_id),
        FOREIGN KEY (task_id) REFERENCES tasks(id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');
    batch.execute('''
      CREATE TABLE task_reads (
        task_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        read_at TEXT NOT NULL,
        PRIMARY KEY (task_id, user_id),
        FOREIGN KEY (task_id) REFERENCES tasks(id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');
    batch.execute('CREATE INDEX idx_task_reads_user ON task_reads(user_id)');
    batch.execute('CREATE INDEX idx_users_role ON users(role)');
    batch.execute('CREATE INDEX idx_users_class ON users(class_id)');
    batch.execute('CREATE INDEX idx_groups_class ON groups(class_id)');
    batch.execute('CREATE INDEX idx_tasks_owner ON tasks(owner_id)');
    batch.execute('CREATE INDEX idx_tasks_class ON tasks(class_id)');
    batch.execute('CREATE INDEX idx_tasks_group ON tasks(group_id)');
    batch.execute('CREATE INDEX idx_tasks_due ON tasks(due_at)');
    batch.execute(
      'CREATE INDEX idx_completions_student ON task_completions(student_id)',
    );
    await batch.commit(noResult: true);
  }

  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // Les migrations sont additives et exécutées dans l'ordre des versions.
    // La version 1 est la création initiale ; les futures versions s'ajoutent
    // ici sans jamais supprimer les données existantes.
    if (oldVersion < 1) {
      await _createSchema(db);
      return;
    }
    if (oldVersion < 2) {
      // Journal des notifications lues : une ligne par tâche et par étudiant.
      await db.execute('''
        CREATE TABLE IF NOT EXISTS task_reads (
          task_id TEXT NOT NULL,
          user_id TEXT NOT NULL,
          read_at TEXT NOT NULL,
          PRIMARY KEY (task_id, user_id),
          FOREIGN KEY (task_id) REFERENCES tasks(id) ON DELETE CASCADE,
          FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        )
      ''');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_task_reads_user '
        'ON task_reads(user_id)',
      );
    }
  }

  /// Données de démonstration créées **une seule fois**, à la création de la
  /// base. Aucun administrateur n'est semé : il est créé par l'utilisateur au
  /// premier lancement avec un mot de passe fort.
  static Future<void> _seedDemoData(Database db) async {
    final String now = DateTime.now().toIso8601String();

    await db.transaction((Transaction txn) async {
      await txn.insert('classes', <String, Object?>{
        'id': 'class-l3',
        'name': 'Licence 3',
        'description':
            'Troisième année de licence en sciences de gestion (ESC Sfax).',
        'created_at': now,
      });
      await txn.insert('classes', <String, Object?>{
        'id': 'class-m1',
        'name': 'Master 1',
        'description': 'Première année de master en finance (ESC Sfax).',
        'created_at': now,
      });
      await txn.insert('groups', <String, Object?>{
        'id': 'group-a',
        'name': 'Groupe A',
        'class_id': 'class-l3',
        'created_at': now,
      });
      await txn.insert('groups', <String, Object?>{
        'id': 'group-b',
        'name': 'Groupe B',
        'class_id': 'class-l3',
        'created_at': now,
      });
      await txn.insert('groups', <String, Object?>{
        'id': 'group-m1',
        'name': 'Groupe M1',
        'class_id': 'class-m1',
        'created_at': now,
      });

      final String demoHash = PasswordHasher.hash('campus2026');
      await txn.insert('users', <String, Object?>{
        'id': 'user-teacher',
        'name': 'Sirine Jmal',
        'email': 'sirine.jmal@escs.rnu.tn',
        'password_hash': demoHash,
        'role': 'teacher',
        'is_active': 1,
        'created_at': now,
      });
      await txn.insert('users', <String, Object?>{
        'id': 'user-student',
        'name': 'Chaima Abessi',
        'email': 'chaima.abessi@etudiant.escs.rnu.tn',
        'password_hash': demoHash,
        'role': 'student',
        'class_id': 'class-l3',
        'group_id': 'group-a',
        'is_active': 1,
        'created_at': now,
      });
      await txn.insert('users', <String, Object?>{
        'id': 'user-student-2',
        'name': 'Nora Diallo',
        'email': 'nora.diallo@etudiant.escs.rnu.tn',
        'password_hash': demoHash,
        'role': 'student',
        'class_id': 'class-l3',
        'group_id': 'group-b',
        'is_active': 1,
        'created_at': now,
      });
      await txn.insert('teacher_classes', <String, Object?>{
        'teacher_id': 'user-teacher',
        'class_id': 'class-l3',
      });
      await txn.insert('teacher_classes', <String, Object?>{
        'teacher_id': 'user-teacher',
        'class_id': 'class-m1',
      });

      final DateTime due = DateTime.now();
      await txn.insert('tasks', <String, Object?>{
        'id': 'task-seed-1',
        'title': 'Rendre le rapport d’analyse financière',
        'course': 'Finance',
        'description': '',
        'due_at': due.add(const Duration(days: 2)).toIso8601String(),
        'priority': 'urgent',
        'owner_id': 'user-student',
        'student_id': 'user-student',
        'class_id': 'class-l3',
        'group_id': 'group-a',
        'is_published': 0,
        'is_done': 0,
        'is_ai_planned': 0,
        'created_at': now,
      });
      await txn.insert('tasks', <String, Object?>{
        'id': 'task-seed-2',
        'title': 'Réviser les chapitres 4 à 6',
        'course': 'Comptabilité générale',
        'description': '',
        'due_at': due.add(const Duration(days: 4)).toIso8601String(),
        'priority': 'medium',
        'owner_id': 'user-student',
        'student_id': 'user-student',
        'class_id': 'class-l3',
        'group_id': 'group-a',
        'is_published': 0,
        'is_done': 1,
        'is_ai_planned': 0,
        'created_at': now,
      });
      await txn.insert('tasks', <String, Object?>{
        'id': 'task-teacher-1',
        'title': 'Rapport de stage – version finale',
        'course': 'Gestion de projet',
        'description': 'Déposer le rapport PDF et la présentation associée.',
        'due_at': due.add(const Duration(days: 3)).toIso8601String(),
        'priority': 'urgent',
        'owner_id': 'user-teacher',
        'class_id': 'class-l3',
        'group_id': 'group-a',
        'is_published': 1,
        'is_done': 0,
        'is_ai_planned': 0,
        'created_at': now,
      });
    });
  }

  static int _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }
}
