import 'dart:async';

import 'package:campus_buddy/data/database/password_hasher.dart';
import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/data/repositories/campus_repository.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/operation_result.dart';
import 'package:campus_buddy/models/school_class.dart';
import 'package:campus_buddy/models/school_group.dart';
import 'package:campus_buddy/models/student_profile.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/services/permission_service.dart';
import 'package:campus_buddy/utils/validators.dart';
import 'package:flutter/foundation.dart';

/// État partagé de l'application : données, comptes et session courante.
///
/// En production, [repository] est la source unique : utilisateurs, classes,
/// groupes et tâches sont lus/écrits dans SQLite. Le mode sans repository
/// (tests, captures) conserve les mêmes règles avec les données de `MockData`.
class CampusDataController extends ChangeNotifier {
  CampusDataController({
    List<CampusEvent>? events,
    List<StudyTask>? tasks,
    StudentProfile? profile,
    List<UserAccount>? accounts,
    List<SchoolClass>? classes,
    List<SchoolGroup>? groups,
    UserAccount? currentUser,
    CampusRepository? repository,
  }) : _events = List<CampusEvent>.of(events ?? MockData.events),
       _tasks = List<StudyTask>.of(tasks ?? MockData.tasks),
       _profile = profile ?? MockData.initialProfile,
       _accounts = List<UserAccount>.of(accounts ?? MockData.accounts),
       _classes = List<SchoolClass>.of(classes ?? MockData.classes),
       _groups = List<SchoolGroup>.of(groups ?? MockData.groups),
       _repository = repository {
    _currentUser = currentUser;
    _hasAdmin = _accounts.any(
      (UserAccount account) => account.role == UserRole.admin,
    );
    _ready = repository == null;
    _refreshStatisticsCache();
  }

  final CampusRepository? _repository;
  List<CampusEvent> _events;
  List<StudyTask> _tasks;
  StudentProfile _profile;
  List<UserAccount> _accounts;
  List<SchoolClass> _classes;
  List<SchoolGroup> _groups;
  UserAccount? _currentUser;
  bool _ready = false;
  bool _hasAdmin = false;
  String? _lastError;
  Map<String, int> _statistics = <String, int>{};

  /// Clés `utilisateur::tâche` des publications déjà consultées. La clé
  /// composite garantit qu'une lecture par un étudiant ne masque jamais la
  /// notification d'un autre étudiant de la même classe.
  final Set<String> _readTaskKeys = <String>{};

  CampusRepository? get repository => _repository;
  bool get isReady => _ready;
  bool get hasAdmin => _hasAdmin;
  bool get requiresAdminSetup => _repository != null && _ready && !_hasAdmin;
  String? get lastError => _lastError;

  List<CampusEvent> get events => List<CampusEvent>.unmodifiable(_events);
  List<StudyTask> get tasks => List<StudyTask>.unmodifiable(_tasks);
  StudentProfile get profile => _profile;
  List<UserAccount> get accounts => List<UserAccount>.unmodifiable(_accounts);
  List<SchoolClass> get classes => List<SchoolClass>.unmodifiable(_classes);
  List<SchoolGroup> get groups => List<SchoolGroup>.unmodifiable(_groups);
  UserAccount? get currentUser => _currentUser;
  Map<String, int> get statistics => Map<String, int>.unmodifiable(_statistics);

  List<CampusEvent> get visibleEvents =>
      PermissionService.canViewEvents(_currentUser)
      ? events
      : const <CampusEvent>[];

  List<StudyTask> get visibleTasks =>
      PermissionService.visibleTasks(_currentUser, _tasks);

  /// Publications destinées à l'étudiant connecté qu'il n'a pas encore
  /// consultées. Elles alimentent la pastille de navigation et le panneau de
  /// notifications du planning.
  List<StudyTask> get unreadPublishedTasks {
    final UserAccount? user = _currentUser;
    if (user == null || user.role != UserRole.student) {
      return const <StudyTask>[];
    }
    final List<StudyTask> unread =
        visibleTasks
            .where(
              (StudyTask task) =>
                  task.isPublished &&
                  !task.isDoneFor(user.id) &&
                  !_readTaskKeys.contains(_readKey(user.id, task.id)),
            )
            .toList()
          ..sort((StudyTask a, StudyTask b) {
            final DateTime dateA = a.createdAt ?? a.due;
            final DateTime dateB = b.createdAt ?? b.due;
            return dateB.compareTo(dateA);
          });
    return List<StudyTask>.unmodifiable(unread);
  }

  int get unreadTaskCount => unreadPublishedTasks.length;

  static String _readKey(String userId, String taskId) => '$userId::$taskId';

  /// Marque comme consultées les publications [tasks] (par défaut, toutes les
  /// notifications en attente de l'étudiant connecté) et enregistre la lecture
  /// dans SQLite pour qu'elle survive à la fermeture de l'application.
  Future<void> markTaskNotificationsRead([Iterable<StudyTask>? tasks]) async {
    final UserAccount? user = _currentUser;
    if (user == null || user.role != UserRole.student) return;
    final List<StudyTask> targets = (tasks ?? unreadPublishedTasks)
        .where((StudyTask task) => task.isPublished)
        .toList();
    if (targets.isEmpty) return;
    _readTaskKeys.addAll(
      targets.map((StudyTask task) => _readKey(user.id, task.id)),
    );
    notifyListeners();
    if (_repository == null) return;
    try {
      await _repository.markTasksRead(
        user.id,
        targets.map((StudyTask task) => task.id),
      );
    } catch (error) {
      _lastError = _describe(error);
      notifyListeners();
    }
  }

  /// Charge la base locale et vérifie l'existence d'un administrateur.
  Future<void> initialize() async {
    if (_repository == null) {
      _ready = true;
      notifyListeners();
      return;
    }
    try {
      final List<Object> loaded = await Future.wait(<Future<Object>>[
        _repository.users(),
        _repository.classes(),
        _repository.groups(),
        _repository.tasks(),
        _repository.statistics(),
      ]);
      _accounts = loaded[0] as List<UserAccount>;
      _classes = loaded[1] as List<SchoolClass>;
      _groups = loaded[2] as List<SchoolGroup>;
      _tasks = loaded[3] as List<StudyTask>;
      _statistics = loaded[4] as Map<String, int>;
      _hasAdmin = _accounts.any(
        (UserAccount account) => account.role == UserRole.admin,
      );
      _lastError = null;
    } catch (error) {
      _lastError = 'Base locale indisponible : ${_describe(error)}';
    } finally {
      _ready = true;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Session et authentification
  // ---------------------------------------------------------------------------

  /// Connexion mémoire immédiate (tests et captures).
  void signIn(UserAccount account) {
    _currentUser = accountById(account.id) ?? account;
    notifyListeners();
  }

  /// Connexion réelle : recharge le compte et ses tâches depuis SQLite.
  Future<void> signInPersisted(UserAccount account) async {
    signIn(account);
    if (_repository == null) return;
    try {
      _currentUser = await _repository.userById(account.id) ?? account;
      _accounts = await _repository.users();
      _classes = await _repository.classes();
      _groups = await _repository.groups();
      _tasks = await _repository.tasksFor(_currentUser!);
      final Set<String> readIds = await _repository.readTaskIds(
        _currentUser!.id,
      );
      _readTaskKeys.addAll(
        readIds.map((String taskId) => _readKey(_currentUser!.id, taskId)),
      );
      _statistics = await _repository.statistics();
      _lastError = null;
    } catch (error) {
      _lastError = 'Connexion impossible : ${_describe(error)}';
    }
    notifyListeners();
  }

  void signOut() {
    _currentUser = null;
    _lastError = null;
    notifyListeners();
  }

  CampusEvent? eventById(String id) {
    for (final CampusEvent event in _events) {
      if (event.id == id) return event;
    }
    return null;
  }

  StudyTask? taskById(String id) {
    for (final StudyTask task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  UserAccount? accountById(String id) {
    for (final UserAccount account in _accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  SchoolClass? classById(String? id) {
    if (id == null) return null;
    for (final SchoolClass item in _classes) {
      if (item.id == id) return item;
    }
    return null;
  }

  SchoolGroup? groupById(String? id) {
    if (id == null) return null;
    for (final SchoolGroup item in _groups) {
      if (item.id == id) return item;
    }
    return null;
  }

  String newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}';

  // ---------------------------------------------------------------------------
  // Helpers internes
  // ---------------------------------------------------------------------------

  OperationResult _forbidden() =>
      const OperationResult.failure('Action réservée à l’administration.');

  /// Applique une mutation en mémoire ou dans SQLite, puis recharge l'état.
  ///
  /// Ce seul chemin remplace les branches dupliquées « mémoire / base » :
  /// les écrans obtiennent le même [OperationResult] dans les deux modes.
  Future<OperationResult> _mutate({
    required VoidCallback inMemory,
    required Future<void> Function(CampusRepository repository) database,
    required Future<void> Function() reload,
  }) async {
    if (_repository == null) {
      inMemory();
      _refreshStatisticsCache();
      notifyListeners();
      return const OperationResult.success();
    }
    try {
      await database(_repository);
      await reload();
      return const OperationResult.success();
    } catch (error) {
      return OperationResult.failure(_describe(error));
    }
  }

  // ---------------------------------------------------------------------------
  // Événements (administration)
  // ---------------------------------------------------------------------------

  /// Modification complète réservée à l'administration.
  void replaceEvent(CampusEvent updated) {
    if (!PermissionService.canManageEvents(_currentUser)) return;
    final int index = _events.indexWhere(
      (CampusEvent event) => event.id == updated.id,
    );
    if (index < 0) return;
    _events = List<CampusEvent>.of(_events)..[index] = updated;
    notifyListeners();
  }

  /// Seul l'étudiant peut modifier le favori d'un événement.
  void setEventFavorite(String eventId, bool isFavorite) {
    if (!PermissionService.canFavoriteEvents(_currentUser)) return;
    final CampusEvent? event = eventById(eventId);
    if (event == null || event.isFavorite == isFavorite) return;
    final int index = _events.indexWhere(
      (CampusEvent item) => item.id == eventId,
    );
    _events = List<CampusEvent>.of(_events)
      ..[index] = event.copyWith(isFavorite: isFavorite);
    notifyListeners();
  }

  void addEvent(CampusEvent event) {
    if (!PermissionService.canManageEvents(_currentUser)) return;
    if (eventById(event.id) != null) return;
    _events = <CampusEvent>[event, ..._events];
    notifyListeners();
  }

  /// Suppression autorisée uniquement par l'administration.
  CampusEvent? removeEvent(String eventId) {
    if (!PermissionService.canManageEvents(_currentUser)) return null;
    final CampusEvent? removed = eventById(eventId);
    if (removed == null) return null;
    _events = List<CampusEvent>.of(_events)
      ..removeWhere((CampusEvent event) => event.id == eventId);
    notifyListeners();
    return removed;
  }

  void toggleFavorite(String eventId) {
    final CampusEvent? event = eventById(eventId);
    if (event == null) return;
    setEventFavorite(eventId, !event.isFavorite);
  }

  // ---------------------------------------------------------------------------
  // Tâches
  // ---------------------------------------------------------------------------

  Future<OperationResult> addTask(StudyTask task) async {
    if (!_canCreateTask(task)) {
      return const OperationResult.failure(
        'Vous n’êtes pas autorisé à créer cette tâche.',
      );
    }
    if (taskById(task.id) != null) {
      return const OperationResult.failure('Cette tâche existe déjà.');
    }
    final StudyTask prepared = _prepareTask(task);
    return _mutate(
      inMemory: () => _tasks = <StudyTask>[prepared, ..._tasks],
      database: (CampusRepository repository) =>
          repository.insertTask(prepared),
      reload: _reloadTasks,
    );
  }

  Future<OperationResult> addTasks(Iterable<StudyTask> tasks) async {
    final List<StudyTask> allowed = tasks.where(_canCreateTask).toList();
    if (allowed.isEmpty) {
      return const OperationResult.failure(
        'Aucune tâche autorisée dans cette sélection.',
      );
    }
    final List<StudyTask> prepared = allowed.map(_prepareTask).toList();
    return _mutate(
      inMemory: () => _tasks = <StudyTask>[...prepared, ..._tasks],
      database: (CampusRepository repository) async {
        for (final StudyTask task in prepared) {
          await repository.insertTask(task);
        }
      },
      reload: _reloadTasks,
    );
  }

  StudyTask _prepareTask(StudyTask task) {
    final UserAccount user = _currentUser!;
    if (!task.isPublished) {
      return task.copyWith(
        ownerId: user.id,
        studentId: user.id,
        classId: task.classId ?? user.classId,
        groupId: task.groupId ?? user.groupId,
        className: task.className ?? user.className,
        groupName: task.groupName ?? user.groupName,
      );
    }
    final SchoolGroup? group = groupById(task.groupId);
    final SchoolClass? schoolClass =
        classById(task.classId ?? group?.classId) ??
        classById(user.classIds.isEmpty ? null : user.classIds.first);
    return task.copyWith(
      ownerId: user.id,
      classId: task.classId ?? group?.classId ?? schoolClass?.id,
      className: task.className ?? group?.className ?? schoolClass?.name,
      groupName: task.groupName ?? group?.name,
      teacherName: task.teacherName ?? user.name,
    );
  }

  bool _canCreateTask(StudyTask task) {
    final UserAccount? user = _currentUser;
    if (user == null) return false;
    if (task.isPublished) {
      if (!PermissionService.canPublishTask(user)) return false;
      if (task.ownerId != user.id) return false;
      return PermissionService.canPublishTo(
        user,
        classId: _targetClassId(task),
        groupId: task.groupId,
      );
    }
    return PermissionService.canManageProfile(user);
  }

  String? _targetClassId(StudyTask task) {
    return task.classId ??
        groupById(task.groupId)?.classId ??
        _groupByLabel(task.groupId)?.classId;
  }

  SchoolGroup? _groupByLabel(String? label) {
    if (label == null) return null;
    for (final SchoolGroup group in _groups) {
      if (group.name == label) return group;
    }
    return null;
  }

  Future<OperationResult> updateTask(StudyTask updated) async {
    final StudyTask? existing = taskById(updated.id);
    if (existing == null) {
      return const OperationResult.failure('Tâche introuvable.');
    }
    if (!PermissionService.canEditTask(_currentUser, existing)) {
      return const OperationResult.failure(
        'Vous ne pouvez modifier que vos propres tâches.',
      );
    }
    if (updated.isPublished &&
        !PermissionService.canPublishTo(
          _currentUser,
          classId: _targetClassId(updated),
          groupId: updated.groupId,
        )) {
      return const OperationResult.failure(
        'Cette classe ne fait pas partie de vos affectations.',
      );
    }
    final int index = _tasks.indexWhere(
      (StudyTask task) => task.id == updated.id,
    );
    return _mutate(
      inMemory: () => _tasks = List<StudyTask>.of(_tasks)..[index] = updated,
      database: (CampusRepository repository) => repository.updateTask(updated),
      reload: _reloadTasks,
    );
  }

  /// Coche une tâche. Pour une publication, l'état est propre à l'étudiant
  /// connecté : la tâche d'origine et les autres étudiants ne changent pas.
  Future<OperationResult> toggleTask(String taskId, bool isDone) async {
    final StudyTask? task = taskById(taskId);
    if (task == null || !PermissionService.canToggleTask(_currentUser, task)) {
      return const OperationResult.failure(
        'Vous ne pouvez pas modifier cette tâche.',
      );
    }
    if (task.isPublished) {
      return togglePublishedTask(taskId, _currentUser!.id);
    }
    return _mutate(
      inMemory: () {
        final int index = _tasks.indexWhere(
          (StudyTask item) => item.id == taskId,
        );
        _tasks = List<StudyTask>.of(_tasks)
          ..[index] = task.copyWith(isDone: isDone);
      },
      database: (CampusRepository repository) =>
          repository.setPersonalDone(taskId, isDone),
      reload: _reloadTasks,
    );
  }

  /// Termine une tâche publiée pour le seul étudiant connecté.
  Future<OperationResult> togglePublishedTask(
    String taskId,
    String userId,
  ) async {
    final StudyTask? task = taskById(taskId);
    if (task == null || !task.isPublished) {
      return const OperationResult.failure('Publication introuvable.');
    }
    if (!PermissionService.canToggleTask(_currentUser, task)) {
      return const OperationResult.failure(
        'Vous ne pouvez pas modifier cette tâche.',
      );
    }
    if (_currentUser?.id != userId) {
      return const OperationResult.failure('Session incohérente.');
    }
    final Set<String> completed = Set<String>.of(task.completedBy);
    final bool nowDone = !completed.remove(userId);
    if (nowDone) completed.add(userId);
    return _mutate(
      inMemory: () {
        final int index = _tasks.indexWhere(
          (StudyTask item) => item.id == taskId,
        );
        _tasks = List<StudyTask>.of(_tasks)
          ..[index] = task.copyWith(completedBy: completed);
      },
      database: (CampusRepository repository) =>
          repository.setCompletion(taskId, userId, isDone: nowDone),
      reload: _reloadTasks,
    );
  }

  /// Retourne la tâche supprimée pour permettre son annulation.
  Future<StudyTask?> removeTask(String taskId) async {
    final StudyTask? task = taskById(taskId);
    if (task == null || !PermissionService.canDeleteTask(_currentUser, task)) {
      return null;
    }
    final OperationResult result = await _mutate(
      inMemory: () =>
          _tasks = List<StudyTask>.of(_tasks)
            ..removeWhere((StudyTask item) => item.id == taskId),
      database: (CampusRepository repository) => repository.deleteTask(taskId),
      reload: _reloadTasks,
    );
    if (result.isSuccess) return task;
    _lastError = result.error;
    notifyListeners();
    return null;
  }

  Future<OperationResult> insertTask(int index, StudyTask task) async {
    if (!PermissionService.canEditTask(_currentUser, task)) {
      return const OperationResult.failure(
        'Restauration non autorisée pour ce compte.',
      );
    }
    if (_tasks.any((StudyTask existing) => existing.id == task.id)) {
      return const OperationResult.failure('Cette tâche existe déjà.');
    }
    final int safeIndex = index.clamp(0, _tasks.length);
    return _mutate(
      inMemory: () =>
          _tasks = List<StudyTask>.of(_tasks)..insert(safeIndex, task),
      database: (CampusRepository repository) => repository.insertTask(task),
      reload: _reloadTasks,
    );
  }

  Future<void> refreshTasks() async {
    if (_repository == null) return;
    try {
      await _reloadTasks();
    } catch (error) {
      _lastError = _describe(error);
      notifyListeners();
    }
  }

  Future<void> _reloadTasks() async {
    if (_repository == null || _currentUser == null) return;
    _tasks = await _repository.tasksFor(_currentUser!);
    _statistics = await _repository.statistics();
    _lastError = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Comptes (administration)
  // ---------------------------------------------------------------------------

  /// Crée le premier administrateur une seule fois, avec un mot de passe fort.
  Future<OperationResult> createInitialAdmin({
    required String name,
    required String email,
    required String password,
    required String confirmation,
  }) async {
    if (_repository == null) {
      return const OperationResult.failure(
        'La base locale n’est pas disponible.',
      );
    }
    if (_hasAdmin) {
      return const OperationResult.failure(
        'Un administrateur existe déjà sur cet appareil.',
      );
    }
    final String cleanName = name.trim();
    final String cleanEmail = email.trim().toLowerCase();
    final String cleanPassword = password.trim();
    final String cleanConfirmation = confirmation.trim();
    if (cleanName.length < 2) {
      return const OperationResult.failure('Saisissez un nom complet.');
    }
    if (!Validators.isEmail(cleanEmail)) {
      return const OperationResult.failure('Adresse e-mail invalide.');
    }
    final String? policyError = PasswordPolicy.validate(cleanPassword);
    if (policyError != null) return OperationResult.failure(policyError);
    if (cleanPassword != cleanConfirmation) {
      return const OperationResult.failure(
        'Les deux mots de passe ne correspondent pas.',
      );
    }
    try {
      await _repository.createFirstAdmin(
        name: cleanName,
        email: cleanEmail,
        password: cleanPassword,
      );
      _accounts = await _repository.users();
      _hasAdmin = true;
      final UserAccount admin = _accounts.firstWhere(
        (UserAccount account) => account.role == UserRole.admin,
      );
      _currentUser = admin;
      _tasks = await _repository.tasksFor(admin);
      _statistics = await _repository.statistics();
      _lastError = null;
      notifyListeners();
      return const OperationResult.success();
    } catch (error) {
      return OperationResult.failure(_describe(error));
    }
  }

  /// Inscription libre d'un étudiant ou d'un enseignant.
  ///
  /// Le compte créé est immédiatement connecté. La création du tout premier
  /// administrateur reste un parcours distinct et sécurisé : elle n'est
  /// possible que tant qu'aucun administrateur n'existe, via
  /// [createInitialAdmin]. Aucun mot de passe n'est jamais stocké en clair.
  Future<OperationResult> registerAccount({
    required String name,
    required String email,
    required String password,
    required String confirmation,
    required UserRole role,
    String? classId,
    String? groupId,
    Set<String> classIds = const <String>{},
  }) async {
    final String cleanName = name.trim();
    final String cleanEmail = email.trim().toLowerCase();
    final String cleanPassword = password.trim();
    final String cleanConfirmation = confirmation.trim();

    if (cleanName.length < 2) {
      return const OperationResult.failure('Saisissez votre nom complet.');
    }
    if (!Validators.isEmail(cleanEmail)) {
      return const OperationResult.failure('Adresse e-mail invalide.');
    }
    final String? policyError = PasswordPolicy.validate(cleanPassword);
    if (policyError != null) return OperationResult.failure(policyError);
    if (cleanPassword != cleanConfirmation) {
      return const OperationResult.failure(
        'Les deux mots de passe ne correspondent pas.',
      );
    }
    if (role == UserRole.admin) {
      return createInitialAdmin(
        name: cleanName,
        email: cleanEmail,
        password: cleanPassword,
        confirmation: cleanConfirmation,
      );
    }
    if (_accounts.any(
      (UserAccount account) => account.email.toLowerCase() == cleanEmail,
    )) {
      return const OperationResult.failure(
        'Cette adresse e-mail est déjà utilisée.',
      );
    }

    String? resolvedClassId;
    String? resolvedGroupId;
    String? className;
    String? groupName;
    if (role == UserRole.student) {
      if (classId == null) {
        return const OperationResult.failure('Choisissez votre classe.');
      }
      final SchoolClass? schoolClass = classById(classId);
      if (schoolClass == null) {
        return const OperationResult.failure('Classe inconnue.');
      }
      if (groupId != null) {
        final SchoolGroup? group = groupById(groupId);
        if (group == null || group.classId != classId) {
          return const OperationResult.failure(
            'Choisissez un groupe de votre classe.',
          );
        }
        resolvedGroupId = group.id;
        groupName = group.name;
      }
      resolvedClassId = schoolClass.id;
      className = schoolClass.name;
    }

    final Set<String> teacherClassIds = <String>{};
    final List<String> teacherClassNames = <String>[];
    if (role == UserRole.teacher) {
      for (final String id in classIds) {
        final SchoolClass? schoolClass = classById(id);
        if (schoolClass == null) {
          return const OperationResult.failure('Classe inconnue.');
        }
        teacherClassIds.add(schoolClass.id);
        teacherClassNames.add(schoolClass.name);
      }
    }

    final UserAccount account = UserAccount(
      id: newId(role.name),
      name: cleanName,
      email: cleanEmail,
      role: role,
      password: cleanPassword,
      classId: resolvedClassId,
      groupId: resolvedGroupId,
      className: className,
      groupName: groupName,
      classIds: teacherClassIds.toList(),
      classNames: teacherClassNames,
      isActive: true,
      createdAt: DateTime.now(),
    );

    if (_repository == null) {
      _accounts = <UserAccount>[..._accounts, account];
      _currentUser = account;
      _hasAdmin = _accounts.any(
        (UserAccount item) => item.role == UserRole.admin,
      );
      _refreshStatisticsCache();
      _lastError = null;
      notifyListeners();
      return const OperationResult.success();
    }

    try {
      await _repository.insertUser(account, password: cleanPassword);
      _accounts = await _repository.users();
      _hasAdmin = _accounts.any(
        (UserAccount item) => item.role == UserRole.admin,
      );
      final UserAccount created = _accounts.firstWhere(
        (UserAccount item) => item.email.toLowerCase() == cleanEmail,
      );
      _currentUser = created;
      _tasks = await _repository.tasksFor(created);
      _statistics = await _repository.statistics();
      _lastError = null;
      notifyListeners();
      return const OperationResult.success();
    } catch (error) {
      return OperationResult.failure(_describe(error));
    }
  }

  Future<OperationResult> addAccount(UserAccount account) async {
    if (!PermissionService.canManageAccounts(_currentUser)) return _forbidden();
    if (account.role == UserRole.admin) {
      return const OperationResult.failure(
        'Le compte administrateur ne peut pas être créé ici.',
      );
    }
    if (accountById(account.id) != null ||
        _accounts.any(
          (UserAccount item) =>
              item.email.toLowerCase() == account.email.toLowerCase(),
        )) {
      return const OperationResult.failure(
        'Cette adresse e-mail est déjà utilisée.',
      );
    }
    if (account.role == UserRole.student &&
        account.classId != null &&
        classById(account.classId) == null) {
      return const OperationResult.failure('Classe inconnue.');
    }
    if (account.role == UserRole.student &&
        account.groupId != null &&
        groupById(account.groupId) == null) {
      return const OperationResult.failure('Groupe inconnu.');
    }
    if (_repository != null) {
      final String? policyError = PasswordPolicy.validate(account.password);
      if (policyError != null) return OperationResult.failure(policyError);
    }
    return _mutate(
      inMemory: () => _accounts = <UserAccount>[account, ..._accounts],
      database: (CampusRepository repository) =>
          repository.insertUser(account, password: account.password),
      reload: _reloadAccounts,
    );
  }

  Future<OperationResult> updateAccount(UserAccount updated) async {
    if (!PermissionService.canManageAccounts(_currentUser)) return _forbidden();
    if (updated.role == UserRole.admin) {
      return const OperationResult.failure(
        'Le compte administrateur ne se modifie pas ici.',
      );
    }
    final UserAccount? existing = accountById(updated.id);
    if (existing == null) {
      return const OperationResult.failure('Compte introuvable.');
    }
    final bool emailUsed = _accounts.any(
      (UserAccount item) =>
          item.id != updated.id &&
          item.email.toLowerCase() == updated.email.toLowerCase(),
    );
    if (emailUsed) {
      return const OperationResult.failure(
        'Cette adresse e-mail est déjà utilisée.',
      );
    }
    if (updated.password.isNotEmpty) {
      final String? policyError = PasswordPolicy.validate(updated.password);
      if (policyError != null) return OperationResult.failure(policyError);
    }
    return _mutate(
      inMemory: () {
        final int index = _accounts.indexWhere(
          (UserAccount account) => account.id == updated.id,
        );
        _accounts = List<UserAccount>.of(_accounts)..[index] = updated;
        if (_currentUser?.id == updated.id) _currentUser = updated;
      },
      database: (CampusRepository repository) => repository.updateUser(
        updated,
        newPassword: updated.password.isEmpty ? null : updated.password,
      ),
      reload: () async {
        await _reloadAccounts();
        if (_currentUser != null) {
          _currentUser =
              accountById(_currentUser!.id) ??
              _currentUser!.copyWith(name: updated.name, email: updated.email);
          _tasks = await _repository!.tasksFor(_currentUser!);
        }
      },
    );
  }

  Future<OperationResult> setAccountActive(UserAccount account, bool isActive) {
    return updateAccount(account.copyWith(isActive: isActive));
  }

  Future<OperationResult> resetPassword(
    String userId,
    String password,
    String confirmation,
  ) async {
    if (!PermissionService.canManageAccounts(_currentUser)) return _forbidden();
    final UserAccount? account = accountById(userId);
    if (account == null) {
      return const OperationResult.failure('Compte introuvable.');
    }
    final String? policyError = PasswordPolicy.validate(password);
    if (policyError != null) return OperationResult.failure(policyError);
    if (password != confirmation) {
      return const OperationResult.failure(
        'Les deux mots de passe ne correspondent pas.',
      );
    }
    return _mutate(
      inMemory: () {
        final int index = _accounts.indexWhere(
          (UserAccount item) => item.id == userId,
        );
        _accounts = List<UserAccount>.of(_accounts)
          ..[index] = account.copyWith(password: password);
      },
      database: (CampusRepository repository) =>
          repository.resetPassword(userId, password),
      reload: _reloadAccounts,
    );
  }

  Future<OperationResult> deleteAccount(UserAccount account) async {
    if (!PermissionService.canManageAccounts(_currentUser)) return _forbidden();
    if (account.role == UserRole.admin || account.id == _currentUser?.id) {
      return const OperationResult.failure(
        'Le compte administrateur connecté ne peut pas être supprimé.',
      );
    }
    return _mutate(
      inMemory: () {
        _accounts = List<UserAccount>.of(_accounts)
          ..removeWhere((UserAccount item) => item.id == account.id);
        _tasks = _tasks
            .where((StudyTask task) => task.ownerId != account.id)
            .toList();
      },
      database: (CampusRepository repository) =>
          repository.deleteUser(account.id),
      reload: () async {
        await _reloadAccounts();
        await _reloadTasks();
      },
    );
  }

  Future<OperationResult> setTeacherClasses(
    String teacherId,
    Set<String> classIds,
  ) async {
    if (!PermissionService.canManageAssignments(_currentUser)) {
      return _forbidden();
    }
    final UserAccount? teacher = accountById(teacherId);
    if (teacher == null || teacher.role != UserRole.teacher) {
      return const OperationResult.failure('Enseignant introuvable.');
    }
    return _mutate(
      inMemory: () {
        final int index = _accounts.indexWhere(
          (UserAccount account) => account.id == teacherId,
        );
        _accounts = List<UserAccount>.of(_accounts)
          ..[index] = teacher.copyWith(
            classIds: classIds.toList(),
            classNames: classIds
                .map((String id) => classById(id)?.name ?? id)
                .toList(),
          );
      },
      database: (CampusRepository repository) =>
          repository.setTeacherClasses(teacherId, classIds),
      reload: _reloadAccounts,
    );
  }

  Future<void> _reloadAccounts() async {
    if (_repository == null) return;
    _accounts = await _repository.users();
    _statistics = await _repository.statistics();
    if (_currentUser != null) {
      _currentUser = accountById(_currentUser!.id) ?? _currentUser;
    }
    _lastError = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Classes et groupes (administration)
  // ---------------------------------------------------------------------------

  Future<OperationResult> addClass(SchoolClass schoolClass) async {
    if (!PermissionService.canManageClasses(_currentUser)) return _forbidden();
    if (schoolClass.name.trim().isEmpty) {
      return const OperationResult.failure('Saisissez un nom de classe.');
    }
    if (_classes.any(
      (SchoolClass item) =>
          item.name.toLowerCase() == schoolClass.name.trim().toLowerCase(),
    )) {
      return const OperationResult.failure('Cette classe existe déjà.');
    }
    return _mutate(
      inMemory: () => _classes = <SchoolClass>[..._classes, schoolClass],
      database: (CampusRepository repository) =>
          repository.insertClass(schoolClass),
      reload: _reloadDirectory,
    );
  }

  Future<OperationResult> updateClass(SchoolClass schoolClass) async {
    if (!PermissionService.canManageClasses(_currentUser)) return _forbidden();
    if (schoolClass.name.trim().isEmpty) {
      return const OperationResult.failure('Saisissez un nom de classe.');
    }
    final int index = _classes.indexWhere(
      (SchoolClass item) => item.id == schoolClass.id,
    );
    if (index < 0) return const OperationResult.failure('Classe inconnue.');
    return _mutate(
      inMemory: () =>
          _classes = List<SchoolClass>.of(_classes)..[index] = schoolClass,
      database: (CampusRepository repository) =>
          repository.updateClass(schoolClass),
      reload: _reloadDirectory,
    );
  }

  Future<OperationResult> deleteClass(String classId) async {
    if (!PermissionService.canManageClasses(_currentUser)) return _forbidden();
    return _mutate(
      inMemory: () {
        _classes = List<SchoolClass>.of(_classes)
          ..removeWhere((SchoolClass item) => item.id == classId);
        _groups = _groups
            .where((SchoolGroup group) => group.classId != classId)
            .toList();
      },
      database: (CampusRepository repository) =>
          repository.deleteClass(classId),
      reload: _reloadDirectory,
    );
  }

  Future<OperationResult> addGroup(SchoolGroup group) async {
    if (!PermissionService.canManageGroups(_currentUser)) return _forbidden();
    if (group.name.trim().isEmpty) {
      return const OperationResult.failure('Saisissez un nom de groupe.');
    }
    if (classById(group.classId) == null) {
      return const OperationResult.failure('Choisissez une classe.');
    }
    if (_groups.any(
      (SchoolGroup item) =>
          item.classId == group.classId &&
          item.name.toLowerCase() == group.name.trim().toLowerCase(),
    )) {
      return const OperationResult.failure(
        'Ce groupe existe déjà dans cette classe.',
      );
    }
    final SchoolGroup prepared = group.copyWith(
      className: classById(group.classId)?.name,
    );
    return _mutate(
      inMemory: () => _groups = <SchoolGroup>[..._groups, prepared],
      database: (CampusRepository repository) =>
          repository.insertGroup(prepared),
      reload: _reloadDirectory,
    );
  }

  Future<OperationResult> updateGroup(SchoolGroup group) async {
    if (!PermissionService.canManageGroups(_currentUser)) return _forbidden();
    if (group.name.trim().isEmpty) {
      return const OperationResult.failure('Saisissez un nom de groupe.');
    }
    if (classById(group.classId) == null) {
      return const OperationResult.failure('Choisissez une classe.');
    }
    final SchoolGroup prepared = group.copyWith(
      className: classById(group.classId)?.name,
    );
    final int index = _groups.indexWhere(
      (SchoolGroup item) => item.id == group.id,
    );
    if (index < 0) return const OperationResult.failure('Groupe inconnu.');
    return _mutate(
      inMemory: () =>
          _groups = List<SchoolGroup>.of(_groups)..[index] = prepared,
      database: (CampusRepository repository) =>
          repository.updateGroup(prepared),
      reload: _reloadDirectory,
    );
  }

  Future<OperationResult> deleteGroup(String groupId) async {
    if (!PermissionService.canManageGroups(_currentUser)) return _forbidden();
    return _mutate(
      inMemory: () =>
          _groups = List<SchoolGroup>.of(_groups)
            ..removeWhere((SchoolGroup item) => item.id == groupId),
      database: (CampusRepository repository) =>
          repository.deleteGroup(groupId),
      reload: _reloadDirectory,
    );
  }

  Future<void> _reloadDirectory() async {
    if (_repository == null) return;
    _classes = await _repository.classes();
    _groups = await _repository.groups();
    _accounts = await _repository.users();
    _statistics = await _repository.statistics();
    _lastError = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Profil et statistiques
  // ---------------------------------------------------------------------------

  void updateProfile(StudentProfile profile) {
    if (!PermissionService.canManageProfile(_currentUser)) return;
    _profile = profile;
    notifyListeners();
  }

  void resetProfile() {
    updateProfile(MockData.initialProfile);
  }

  void _refreshStatisticsCache() {
    _statistics = <String, int>{
      'users': _accounts.length,
      'admins': _accounts
          .where((UserAccount account) => account.role == UserRole.admin)
          .length,
      'teachers': _accounts
          .where((UserAccount account) => account.role == UserRole.teacher)
          .length,
      'students': _accounts
          .where((UserAccount account) => account.role == UserRole.student)
          .length,
      'active_users': _accounts
          .where((UserAccount account) => account.isActive)
          .length,
      'classes': _classes.length,
      'groups': _groups.length,
      'tasks': _tasks.length,
      'published_tasks': _tasks
          .where((StudyTask task) => task.isPublished)
          .length,
      'personal_tasks': _tasks
          .where((StudyTask task) => !task.isPublished)
          .length,
      'completions': _tasks.fold<int>(
        0,
        (int sum, StudyTask task) => sum + task.completedBy.length,
      ),
    };
  }

  String _describe(Object error) {
    final String message = error is StateError ? error.message : '$error';
    if (message.contains('UNIQUE constraint failed: users.email')) {
      return 'Cette adresse e-mail est déjà utilisée.';
    }
    if (message.contains('UNIQUE constraint failed: classes.name')) {
      return 'Ce nom de classe existe déjà.';
    }
    if (message.contains('UNIQUE constraint failed: groups.class_id')) {
      return 'Ce groupe existe déjà dans cette classe.';
    }
    if (message.contains('FOREIGN KEY constraint failed')) {
      return 'Cette donnée est encore utilisée par un autre élément.';
    }
    if (message.contains('database is locked')) {
      return 'La base locale est occupée. Réessayez.';
    }
    return message;
  }
}
