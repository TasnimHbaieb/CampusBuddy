import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';

/// Unique source de vérité pour les droits des trois sessions.
///
/// Aucun widget ne compare directement le rôle : l'interface demande toujours
/// cette abstraction, ce qui rend les règles testables et modifiables en un
/// seul endroit.
abstract final class PermissionService {
  static bool canManageEvents(UserAccount? user) =>
      user?.role == UserRole.admin;

  static bool canManageAccounts(UserAccount? user) =>
      user?.role == UserRole.admin;

  static bool canManageClasses(UserAccount? user) =>
      user?.role == UserRole.admin;

  static bool canManageGroups(UserAccount? user) =>
      user?.role == UserRole.admin;

  static bool canManageAssignments(UserAccount? user) =>
      user?.role == UserRole.admin;

  static bool canViewEvents(UserAccount? user) => user != null;

  static bool canFavoriteEvents(UserAccount? user) =>
      user?.role == UserRole.student;

  static bool canUseAssistant(UserAccount? user) => user != null;

  static bool canManageProfile(UserAccount? user) =>
      user?.role == UserRole.student;

  static bool canPublishTask(UserAccount? user) =>
      user?.role == UserRole.teacher;

  /// Un enseignant ne publie que pour une classe qui lui est affectée.
  ///
  /// Les comptes historiques sans affectation explicite restent tolérés pour
  /// les jeux de démonstration, mais l'administration renseigne toujours les
  /// classes réelles.
  static bool canPublishTo(
    UserAccount? user, {
    String? classId,
    String? groupId,
  }) {
    if (!canPublishTask(user)) return false;
    if (user!.classIds.isEmpty) return true;
    if (classId == null) return false;
    return user.classIds.contains(classId);
  }

  /// Un enseignant ne modifie que ses propres tâches publiées ; un étudiant ne
  /// modifie que ses tâches personnelles. L'administration ne gère pas de
  /// tâches pédagogiques.
  static bool canEditTask(UserAccount? user, StudyTask task) {
    if (user == null) return false;
    if (user.role == UserRole.teacher) {
      if (!task.isPublished || task.ownerId != user.id) return false;
      if (task.classId == null || user.classIds.isEmpty) return true;
      return user.classIds.contains(task.classId);
    }
    if (user.role == UserRole.student) {
      return !task.isPublished &&
          (task.ownerId == null || task.ownerId == user.id);
    }
    return false;
  }

  static bool canDeleteTask(UserAccount? user, StudyTask task) =>
      canEditTask(user, task);

  /// Une tâche publiée est visible par les étudiants de la classe ou du groupe
  /// concerné et par son auteur. Une tâche personnelle reste privée à son
  /// propriétaire.
  ///
  /// Les identifiants SQLite sont prioritaires ; les libellés restent acceptés
  /// pour les comptes de démonstration historiques.
  static bool canSeeTask(UserAccount? user, StudyTask task) {
    if (user == null) return false;
    if (!task.isPublished) {
      return user.role == UserRole.student &&
          (task.ownerId == null || task.ownerId == user.id);
    }
    if (user.role == UserRole.teacher) return task.ownerId == user.id;
    if (user.role == UserRole.admin) return true;
    if (user.role != UserRole.student) return false;
    final bool groupMatch =
        task.groupId != null &&
        (task.groupId == user.groupId || task.groupId == user.groupName);
    final bool classMatch =
        task.groupId == null &&
        task.classId != null &&
        (task.classId == user.classId || task.classId == user.className);
    return groupMatch || classMatch;
  }

  /// Un étudiant peut cocher une tâche personnelle ou une tâche publiée de son
  /// groupe. L'état coché d'une publication est stocké par étudiant.
  static bool canToggleTask(UserAccount? user, StudyTask task) {
    if (user == null || user.role != UserRole.student) return false;
    if (!task.isPublished) return canEditTask(user, task);
    return canSeeTask(user, task);
  }

  static bool canDisableAccount(UserAccount? user, UserAccount target) =>
      user != null && user.role == UserRole.admin && target.id != user.id;

  static List<StudyTask> visibleTasks(
    UserAccount? user,
    Iterable<StudyTask> tasks,
  ) => tasks.where((StudyTask task) => canSeeTask(user, task)).toList();

  static List<UserAccount> manageableAccounts(
    UserAccount? user,
    Iterable<UserAccount> accounts,
  ) {
    if (!canManageAccounts(user)) return const <UserAccount>[];
    return accounts
        .where((UserAccount account) => account.id != user!.id)
        .toList();
  }
}
