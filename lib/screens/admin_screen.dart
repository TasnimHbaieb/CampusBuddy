import 'package:campus_buddy/data/database/password_hasher.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_category.dart';
import 'package:campus_buddy/models/event_editor_arguments.dart';
import 'package:campus_buddy/models/operation_result.dart';
import 'package:campus_buddy/models/school_class.dart';
import 'package:campus_buddy/models/school_group.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/routes.dart';
import 'package:campus_buddy/services/permission_service.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:campus_buddy/utils/validators.dart';
import 'package:campus_buddy/widgets/account_editor_sheet.dart';
import 'package:campus_buddy/widgets/app_snack_bar.dart';
import 'package:campus_buddy/widgets/confirm_dialog.dart';
import 'package:campus_buddy/widgets/empty_state.dart';
import 'package:campus_buddy/widgets/school_editor_sheets.dart';
import 'package:campus_buddy/widgets/stat_card.dart';
import 'package:flutter/material.dart';

/// Espace administration : événements, utilisateurs, classes, groupes,
/// affectations et tableau de bord issu de SQLite.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  bool _busy = false;

  void _showSnackBar(String message) => showAppSnackBar(context, message);

  Future<void> _run(
    Future<OperationResult> operation,
    String successMessage,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    final OperationResult result = await operation;
    if (!mounted) return;
    setState(() => _busy = false);
    _showSnackBar(
      result.isSuccess ? successMessage : (result.error ?? 'Erreur.'),
    );
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    String confirmLabel = 'Supprimer',
  }) {
    return showConfirmDialog(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
    );
  }

  // --- Événements -----------------------------------------------------------

  Future<void> _openEventEditor([CampusEvent? event]) async {
    final Object? result = await Navigator.pushNamed(
      context,
      Routes.eventEditor,
      arguments: EventEditorArguments(event: event),
    );
    if (!mounted || result is! CampusEvent) return;
    final CampusDataController data = CampusDataScope.of(context);
    if (event == null) {
      data.addEvent(result);
      _showSnackBar('Événement « ${result.title} » créé.');
    } else {
      data.replaceEvent(result);
      _showSnackBar('Événement « ${result.title} » modifié.');
    }
  }

  Future<void> _deleteEvent(CampusEvent event) async {
    final bool confirmed = await _confirm(
      title: 'Supprimer cet événement ?',
      message:
          '« ${event.title} » sera retiré de l’accueil et de l’assistant. '
          'Cette action ne peut pas être annulée.',
    );
    if (!confirmed || !mounted) return;
    CampusDataScope.of(context).removeEvent(event.id);
    _showSnackBar('Événement supprimé.');
  }

  // --- Comptes --------------------------------------------------------------

  Future<void> _openAccountEditor([UserAccount? account]) async {
    final CampusDataController data = CampusDataScope.of(context);
    final UserAccount? result = await showModalBottomSheet<UserAccount>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext context) => AccountEditorSheet(
        account: account,
        classes: data.classes,
        groups: data.groups,
      ),
    );
    if (!mounted || result == null) return;
    if (account == null) {
      await _run(data.addAccount(result), 'Compte de ${result.name} créé.');
    } else {
      await _run(
        data.updateAccount(result),
        'Compte de ${result.name} mis à jour.',
      );
    }
  }

  Future<void> _setAccountActive(UserAccount account, bool value) async {
    final CampusDataController data = CampusDataScope.of(context);
    await _run(
      data.setAccountActive(account, value),
      value
          ? '${account.name} peut à nouveau se connecter.'
          : '${account.name} ne peut plus se connecter.',
    );
  }

  Future<void> _resetPassword(UserAccount account) async {
    final String? password = await showDialog<String>(
      context: context,
      builder: (BuildContext context) => _PasswordResetDialog(account: account),
    );
    if (!mounted || password == null) return;
    final CampusDataController data = CampusDataScope.of(context);
    await _run(
      data.resetPassword(account.id, password, password),
      'Mot de passe de ${account.name} réinitialisé.',
    );
  }

  Future<void> _deleteAccount(UserAccount account) async {
    final bool confirmed = await _confirm(
      title: 'Supprimer ce compte ?',
      message:
          'Le compte de ${account.name} et ses tâches seront supprimés de la '
          'base locale. Cette action ne peut pas être annulée.',
    );
    if (!confirmed || !mounted) return;
    final CampusDataController data = CampusDataScope.of(context);
    await _run(
      data.deleteAccount(account),
      'Compte de ${account.name} supprimé.',
    );
  }

  // --- Classes et groupes ---------------------------------------------------

  Future<void> _openClassEditor([SchoolClass? schoolClass]) async {
    final SchoolClass? result = await showModalBottomSheet<SchoolClass>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext context) =>
          ClassEditorSheet(schoolClass: schoolClass),
    );
    if (!mounted || result == null) return;
    final CampusDataController data = CampusDataScope.of(context);
    if (schoolClass == null) {
      await _run(data.addClass(result), 'Classe « ${result.name} » créée.');
    } else {
      await _run(
        data.updateClass(result),
        'Classe « ${result.name} » modifiée.',
      );
    }
  }

  Future<void> _deleteClass(SchoolClass schoolClass) async {
    final bool confirmed = await _confirm(
      title: 'Supprimer cette classe ?',
      message:
          'Les groupes de « ${schoolClass.name} » seront supprimés. Les '
          'étudiants et enseignants concernés resteront dans la base.',
    );
    if (!confirmed || !mounted) return;
    final CampusDataController data = CampusDataScope.of(context);
    await _run(
      data.deleteClass(schoolClass.id),
      'Classe « ${schoolClass.name} » supprimée.',
    );
  }

  Future<void> _openClassDetails(SchoolClass schoolClass) async {
    final CampusDataController data = CampusDataScope.of(context);
    final List<UserAccount> students = data.accounts
        .where(
          (UserAccount account) =>
              account.role == UserRole.student &&
              account.classId == schoolClass.id,
        )
        .toList();
    final List<UserAccount> teachers = data.accounts
        .where(
          (UserAccount account) =>
              account.role == UserRole.teacher &&
              account.classIds.contains(schoolClass.id),
        )
        .toList();
    final List<SchoolGroup> groups = data.groups
        .where((SchoolGroup group) => group.classId == schoolClass.id)
        .toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext context) => _DirectoryDetailsSheet(
        title: schoolClass.name,
        subtitle: schoolClass.description.isEmpty
            ? 'Détail de la classe'
            : schoolClass.description,
        students: students,
        teachers: teachers,
        groups: groups,
      ),
    );
  }

  Future<void> _openGroupDetails(SchoolGroup group) async {
    final CampusDataController data = CampusDataScope.of(context);
    final List<UserAccount> students = data.accounts
        .where(
          (UserAccount account) =>
              account.role == UserRole.student && account.groupId == group.id,
        )
        .toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext context) => _DirectoryDetailsSheet(
        title: group.name,
        subtitle:
            '${group.className ?? data.classById(group.classId)?.name ?? 'Classe inconnue'} · membres du groupe',
        students: students,
      ),
    );
  }

  Future<void> _openGroupEditor([SchoolGroup? group]) async {
    final CampusDataController data = CampusDataScope.of(context);
    if (data.classes.isEmpty) {
      _showSnackBar('Créez d’abord une classe.');
      return;
    }
    final SchoolGroup? result = await showModalBottomSheet<SchoolGroup>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext context) =>
          GroupEditorSheet(group: group, classes: data.classes),
    );
    if (!mounted || result == null) return;
    if (group == null) {
      await _run(data.addGroup(result), 'Groupe « ${result.name} » créé.');
    } else {
      await _run(
        data.updateGroup(result),
        'Groupe « ${result.name} » modifié.',
      );
    }
  }

  Future<void> _deleteGroup(SchoolGroup group) async {
    final bool confirmed = await _confirm(
      title: 'Supprimer ce groupe ?',
      message:
          'Les étudiants rattachés à « ${group.name} » n’auront plus de groupe. '
          'Les tâches publiées pour ce groupe ne leur seront plus visibles.',
    );
    if (!confirmed || !mounted) return;
    final CampusDataController data = CampusDataScope.of(context);
    await _run(
      data.deleteGroup(group.id),
      'Groupe « ${group.name} » supprimé.',
    );
  }

  Future<void> _setTeacherClass(
    UserAccount teacher,
    String classId,
    bool selected,
  ) async {
    final Set<String> classIds = <String>{...teacher.classIds};
    if (selected) {
      classIds.add(classId);
    } else {
      classIds.remove(classId);
    }
    final CampusDataController data = CampusDataScope.of(context);
    await _run(
      data.setTeacherClasses(teacher.id, classIds),
      'Affectations de ${teacher.name} mises à jour.',
    );
  }

  // --- Construction ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CampusDataController data = CampusDataScope.of(context);
    final List<CampusEvent> events = data.events;
    final List<UserAccount> accounts = PermissionService.manageableAccounts(
      data.currentUser,
      data.accounts,
    );
    final Map<String, int> stats = data.statistics;
    final List<(IconData, String, String)> summary =
        <(IconData, String, String)>[
          (Icons.event_outlined, 'Événements', '${events.length}'),
          (Icons.people_outline, 'Comptes', '${stats['users'] ?? 0}'),
          (Icons.school_outlined, 'Classes', '${stats['classes'] ?? 0}'),
        ];
    final List<UserAccount> teachers = data.accounts
        .where((UserAccount account) => account.role == UserRole.teacher)
        .toList();
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: DefaultTabController(
            length: 6,
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Row(
                    children: <Widget>[
                      CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Icon(
                          Icons.admin_panel_settings_outlined,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Administration',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${data.currentUser?.name ?? 'Session'} · '
                              '${stats['users'] ?? 0} comptes · '
                              '${stats['classes'] ?? 0} classes · '
                              '${stats['published_tasks'] ?? 0} publications',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: <Widget>[
                      for (
                        int index = 0;
                        index < summary.length;
                        index++
                      ) ...<Widget>[
                        if (index > 0) const SizedBox(width: 8),
                        Expanded(
                          child: StatCard(
                            icon: summary[index].$1,
                            label: summary[index].$2,
                            value: summary[index].$3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: const <Widget>[
                    Tab(
                      icon: Icon(Icons.event_note_outlined),
                      text: 'Événements',
                    ),
                    Tab(icon: Icon(Icons.people_outline), text: 'Utilisateurs'),
                    Tab(icon: Icon(Icons.school_outlined), text: 'Classes'),
                    Tab(icon: Icon(Icons.groups_outlined), text: 'Groupes'),
                    Tab(
                      icon: Icon(Icons.assignment_ind_outlined),
                      text: 'Affectations',
                    ),
                    Tab(
                      icon: Icon(Icons.insights_outlined),
                      text: 'Tableau de bord',
                    ),
                  ],
                ),
                if (_busy) const LinearProgressIndicator(minHeight: 2),
                Expanded(
                  child: TabBarView(
                    children: <Widget>[
                      _buildEvents(theme, events),
                      _buildAccounts(accounts),
                      _buildClasses(data),
                      _buildGroups(data),
                      _buildAssignments(theme, teachers, data),
                      _buildDashboard(theme, data, events),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEvents(ThemeData theme, List<CampusEvent> events) {
    return _AdminSection(
      subtitle: 'Créer, modifier ou supprimer un événement du campus.',
      actionLabel: 'Nouvel événement',
      onAction: () => _openEventEditor(),
      emptyIcon: Icons.event_busy_outlined,
      emptyTitle: 'Aucun événement',
      emptyMessage: 'Créez le premier événement visible par les étudiants.',
      childCount: events.length,
      itemBuilder: (int index) {
        final CampusEvent event = events[index];
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                event.imageAsset,
                width: 62,
                height: 62,
                fit: BoxFit.cover,
              ),
            ),
            title: Text(
              event.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              '${event.category.label} · '
              '${formatLongDate(event.start)}\n${event.location}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            isThreeLine: true,
            trailing: _ActionMenu(
              tooltip: 'Actions sur l’événement',
              onSelected: (String action) {
                if (action == 'edit') _openEventEditor(event);
                if (action == 'delete') _deleteEvent(event);
              },
              items: const <String, String>{
                'edit': 'Modifier',
                'delete': 'Supprimer',
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildAccounts(List<UserAccount> accounts) {
    return _AdminSection(
      subtitle: 'Créer, modifier, désactiver ou supprimer un compte.',
      actionLabel: 'Ajouter',
      actionIcon: Icons.person_add_alt_1,
      onAction: () => _openAccountEditor(),
      emptyIcon: Icons.people_outline,
      emptyTitle: 'Aucun compte',
      emptyMessage: 'Ajoutez un étudiant ou un enseignant.',
      childCount: accounts.length,
      itemBuilder: (int index) {
        final UserAccount account = accounts[index];
        final String scope = account.role == UserRole.teacher
            ? (account.classNames.isEmpty
                  ? 'Aucune classe affectée'
                  : account.classNames.join(', '))
            : '${account.className ?? 'Sans classe'} · '
                  '${account.groupName ?? 'Sans groupe'}';
        return _AdminTile(
          icon: account.role == UserRole.teacher
              ? Icons.co_present_outlined
              : Icons.school_outlined,
          active: account.isActive,
          title: account.name,
          subtitle: '${account.role.label} · ${account.email}\n$scope',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Switch(
                value: account.isActive,
                onChanged: _busy
                    ? null
                    : (bool value) => _setAccountActive(account, value),
              ),
              _ActionMenu(
                tooltip: 'Actions sur le compte',
                onSelected: (String action) {
                  if (action == 'edit') _openAccountEditor(account);
                  if (action == 'password') _resetPassword(account);
                  if (action == 'delete') _deleteAccount(account);
                },
                items: const <String, String>{
                  'edit': 'Modifier',
                  'password': 'Réinitialiser le mot de passe',
                  'delete': 'Supprimer',
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildClasses(CampusDataController data) {
    return _AdminSection(
      subtitle: 'Chaque classe regroupe des groupes et des étudiants.',
      actionLabel: 'Nouvelle classe',
      onAction: () => _openClassEditor(),
      emptyIcon: Icons.school_outlined,
      emptyTitle: 'Aucune classe',
      emptyMessage: 'Créez une classe avant d’ajouter des groupes.',
      childCount: data.classes.length,
      itemBuilder: (int index) {
        final SchoolClass schoolClass = data.classes[index];
        final int groups = data.groups
            .where((SchoolGroup group) => group.classId == schoolClass.id)
            .length;
        final int students = data.accounts
            .where(
              (UserAccount account) =>
                  account.role == UserRole.student &&
                  account.classId == schoolClass.id,
            )
            .length;
        return _AdminTile(
          icon: Icons.school_outlined,
          title: schoolClass.name,
          subtitle:
              '${schoolClass.description.isEmpty ? 'Sans description' : schoolClass.description}\n'
              '$groups groupe${groups > 1 ? 's' : ''} · '
              '$students étudiant${students > 1 ? 's' : ''}',
          onTap: () => _openClassDetails(schoolClass),
          trailing: _ActionMenu(
            tooltip: 'Actions sur la classe',
            onSelected: (String action) {
              if (action == 'edit') _openClassEditor(schoolClass);
              if (action == 'delete') _deleteClass(schoolClass);
            },
            items: const <String, String>{
              'edit': 'Modifier',
              'delete': 'Supprimer',
            },
          ),
        );
      },
    );
  }

  Widget _buildGroups(CampusDataController data) {
    final ThemeData theme = Theme.of(context);
    return _AdminSection(
      subtitle: 'Un groupe cible les publications d’une classe.',
      actionLabel: 'Nouveau groupe',
      onAction: () => _openGroupEditor(),
      emptyIcon: Icons.groups_outlined,
      emptyTitle: 'Aucun groupe',
      emptyMessage: 'Créez un groupe dans une classe existante.',
      childCount: data.groups.length,
      itemBuilder: (int index) {
        final SchoolGroup group = data.groups[index];
        final int students = data.accounts
            .where(
              (UserAccount account) =>
                  account.role == UserRole.student &&
                  account.groupId == group.id,
            )
            .length;
        return _AdminTile(
          icon: Icons.group_outlined,
          background: theme.colorScheme.secondaryContainer,
          foreground: theme.colorScheme.onSecondaryContainer,
          title: group.name,
          subtitle:
              '${group.className ?? data.classById(group.classId)?.name ?? 'Classe inconnue'} · '
              '$students étudiant${students > 1 ? 's' : ''}',
          onTap: () => _openGroupDetails(group),
          trailing: _ActionMenu(
            tooltip: 'Actions sur le groupe',
            onSelected: (String action) {
              if (action == 'edit') _openGroupEditor(group);
              if (action == 'delete') _deleteGroup(group);
            },
            items: const <String, String>{
              'edit': 'Modifier',
              'delete': 'Supprimer',
            },
          ),
        );
      },
    );
  }

  Widget _buildAssignments(
    ThemeData theme,
    List<UserAccount> teachers,
    CampusDataController data,
  ) {
    return _AdminSection(
      subtitle:
          'Cochez les classes dans lesquelles chaque enseignant peut publier.',
      emptyIcon: Icons.co_present_outlined,
      emptyTitle: 'Aucun enseignant',
      emptyMessage: 'Ajoutez un enseignant dans l’onglet Utilisateurs.',
      childCount: teachers.length,
      itemBuilder: (int index) {
        final UserAccount teacher = teachers[index];
        return Card(
          child: ExpansionTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.tertiaryContainer,
              child: Icon(
                Icons.co_present_outlined,
                color: theme.colorScheme.onTertiaryContainer,
              ),
            ),
            title: Text(
              teacher.name,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              teacher.classNames.isEmpty
                  ? 'Aucune classe affectée'
                  : teacher.classNames.join(', '),
            ),
            children: <Widget>[
              for (final SchoolClass schoolClass in data.classes)
                CheckboxListTile(
                  dense: true,
                  title: Text(schoolClass.name),
                  value: teacher.classIds.contains(schoolClass.id),
                  onChanged: _busy
                      ? null
                      : (bool? selected) => _setTeacherClass(
                          teacher,
                          schoolClass.id,
                          selected ?? false,
                        ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDashboard(
    ThemeData theme,
    CampusDataController data,
    List<CampusEvent> events,
  ) {
    final Map<String, int> stats = data.statistics;
    final List<StudyTask> published =
        data.tasks.where((StudyTask task) => task.isPublished).toList()
          ..sort((StudyTask a, StudyTask b) => a.due.compareTo(b.due));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final (IconData, String, String, String) tile
                in <(IconData, String, String, String)>[
                  (
                    Icons.people_alt_outlined,
                    'Utilisateurs',
                    '${stats['users'] ?? 0}',
                    '${stats['active_users'] ?? 0} actifs',
                  ),
                  (
                    Icons.co_present_outlined,
                    'Enseignants',
                    '${stats['teachers'] ?? 0}',
                    '${stats['admins'] ?? 0} administrateur(s)',
                  ),
                  (
                    Icons.school_outlined,
                    'Étudiants',
                    '${stats['students'] ?? 0}',
                    '${stats['groups'] ?? 0} groupes',
                  ),
                  (
                    Icons.school,
                    'Classes',
                    '${stats['classes'] ?? 0}',
                    '${stats['groups'] ?? 0} groupes',
                  ),
                  (
                    Icons.campaign_outlined,
                    'Publications',
                    '${stats['published_tasks'] ?? 0}',
                    '${stats['personal_tasks'] ?? 0} tâches personnelles',
                  ),
                  (
                    Icons.task_alt,
                    'Validations',
                    '${stats['completions'] ?? 0}',
                    '${events.length} événements',
                  ),
                ])
              _DashboardTile(
                icon: tile.$1,
                label: tile.$2,
                value: tile.$3,
                detail: tile.$4,
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'Publications des enseignants',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        if (published.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Aucune publication enregistrée pour le moment.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          )
        else
          for (final StudyTask task in published)
            Card(
              child: ListTile(
                leading: const Icon(Icons.campaign_outlined),
                title: Text(task.title),
                subtitle: Text(
                  '${task.course} · ${task.groupName ?? task.className ?? 'Classe entière'}\n'
                  '${task.teacherName ?? 'Enseignant'} · '
                  '${formatDueDate(task.due)} · '
                  '${task.completedBy.length} validation(s)',
                ),
                isThreeLine: true,
              ),
            ),
      ],
    );
  }
}

class _AdminSection extends StatelessWidget {
  const _AdminSection({
    required this.subtitle,
    required this.childCount,
    required this.itemBuilder,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
    this.actionLabel,
    this.actionIcon = Icons.add,
    this.onAction,
  });

  final String subtitle;
  final int childCount;
  final Widget Function(int index) itemBuilder;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyMessage;
  final String? actionLabel;
  final IconData actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Widget? action = actionLabel == null
        ? null
        : FilledButton.icon(
            onPressed: onAction,
            icon: Icon(actionIcon),
            label: Text(actionLabel!),
          );
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
          child: Row(
            children: <Widget>[
              Expanded(child: Text(subtitle, style: theme.textTheme.bodySmall)),
              if (action != null) ...<Widget>[const SizedBox(width: 8), action],
            ],
          ),
        ),
        Expanded(
          child: childCount == 0
              ? EmptyState(
                  icon: emptyIcon,
                  title: emptyTitle,
                  message: emptyMessage,
                  action: action,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: childCount,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (BuildContext context, int index) =>
                      itemBuilder(index),
                ),
        ),
      ],
    );
  }
}

class _ActionMenu extends StatelessWidget {
  const _ActionMenu({
    required this.tooltip,
    required this.onSelected,
    required this.items,
  });

  final String tooltip;
  final ValueChanged<String> onSelected;
  final Map<String, String> items;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: tooltip,
      onSelected: onSelected,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        for (final MapEntry<String, String> item in items.entries)
          PopupMenuItem<String>(value: item.key, child: Text(item.value)),
      ],
    );
  }
}

class _AdminTile extends StatelessWidget {
  const _AdminTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.background,
    this.foreground,
    this.active = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? background;
  final Color? foreground;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor:
              background ??
              (active
                  ? theme.colorScheme.primaryContainer
                  : theme.colorScheme.surfaceContainerHighest),
          child: Icon(
            icon,
            color:
                foreground ??
                (active
                    ? theme.colorScheme.onPrimaryContainer
                    : theme.colorScheme.outline),
          ),
        ),
        title: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(subtitle),
        isThreeLine: true,
        trailing: trailing,
      ),
    );
  }
}

class _DirectoryDetailsSheet extends StatelessWidget {
  const _DirectoryDetailsSheet({
    required this.title,
    required this.subtitle,
    required this.students,
    this.teachers = const <UserAccount>[],
    this.groups = const <SchoolGroup>[],
  });

  final String title;
  final String subtitle;
  final List<UserAccount> students;
  final List<UserAccount> teachers;
  final List<SchoolGroup> groups;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(subtitle, style: theme.textTheme.bodySmall),
            if (teachers.isNotEmpty) ...<Widget>[
              const SizedBox(height: 16),
              Text(
                'Enseignants affectés',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              for (final UserAccount teacher in teachers)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.co_present_outlined),
                  title: Text(teacher.name),
                  subtitle: Text(teacher.email),
                ),
            ],
            if (groups.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'Groupes',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: <Widget>[
                  for (final SchoolGroup group in groups)
                    Chip(
                      avatar: const Icon(Icons.groups_outlined, size: 16),
                      label: Text(group.name),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Étudiants (${students.length})',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (students.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Aucun étudiant rattaché pour le moment.',
                  style: theme.textTheme.bodySmall,
                ),
              )
            else
              for (final UserAccount student in students)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: student.isActive
                        ? theme.colorScheme.primaryContainer
                        : theme.colorScheme.surfaceContainerHighest,
                    child: Icon(
                      Icons.school_outlined,
                      size: 17,
                      color: student.isActive
                          ? theme.colorScheme.onPrimaryContainer
                          : theme.colorScheme.outline,
                    ),
                  ),
                  title: Text(student.name),
                  subtitle: Text(
                    '${student.email} · '
                    '${student.groupName ?? 'Sans groupe'}',
                  ),
                  trailing: student.isActive
                      ? null
                      : Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            'Désactivé',
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                ),
          ],
        ),
      ),
    );
  }
}

class _PasswordResetDialog extends StatefulWidget {
  const _PasswordResetDialog({required this.account});

  final UserAccount account;

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmationController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_passwordController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Mot de passe de ${widget.account.name}'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextFormField(
              controller: _passwordController,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nouveau mot de passe',
                helperText: '8 caractères minimum, avec lettre et chiffre.',
              ),
              validator: PasswordPolicy.validate,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmationController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirmer'),
              validator: (String? value) =>
                  Validators.confirmation(value, _passwordController.text),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Réinitialiser')),
      ],
    );
  }
}

class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SizedBox(
      width: 170,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, size: 20, color: theme.colorScheme.primary),
              const SizedBox(height: 8),
              Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(detail, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
