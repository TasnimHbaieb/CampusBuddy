import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/routes.dart';
import 'package:campus_buddy/screens/admin_screen.dart';
import 'package:campus_buddy/screens/ai_assistant_screen.dart';
import 'package:campus_buddy/screens/home_screen.dart';
import 'package:campus_buddy/screens/planner_screen.dart';
import 'package:campus_buddy/screens/profile_screen.dart';
import 'package:campus_buddy/screens/teacher_tasks_screen.dart';
import 'package:campus_buddy/services/ai_service.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:campus_buddy/theme/app_theme.dart';
import 'package:campus_buddy/widgets/brand_logo.dart';
import 'package:campus_buddy/widgets/session_header.dart';
import 'package:flutter/material.dart';

/// Coque principale : onglets et écrans adaptés au rôle de la session.
///
/// La navigation s'adapte à la largeur disponible : barre inférieure sur
/// téléphone, rail latéral sur tablette et bureau. Le contenu garde la même
/// hiérarchie dans les deux cas.
class MainShell extends StatefulWidget {
  const MainShell({this.aiService, this.aiClock, super.key});

  /// Dépendances facultatives injectées par les tests et les captures.
  final AiService? aiService;
  final DateTime Function()? aiClock;

  @override
  State<MainShell> createState() => _MainShellState();
}

/// Élément de navigation commun aux deux présentations (barre et rail).
class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final UserAccount? user = CampusDataScope.of(context).currentUser;
    // Après connexion, l'administration et l'enseignant arrivent directement
    // sur leur espace de travail ; l'étudiant arrive sur l'accueil.
    _selectedIndex = user == null || user.role == UserRole.student ? 0 : 1;
  }

  void _select(int index) {
    if (index == _selectedIndex) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _selectedIndex = index);
  }

  void _openAssistant() => _select(2);

  /// Ajoute la pastille des notifications au planning de l'étudiant.
  Widget _withBadge(UserAccount user, Widget icon, int index) {
    final int count = CampusDataScope.of(context).unreadTaskCount;
    if (index != 1 || user.role != UserRole.student || count == 0) return icon;
    return Badge.count(count: count, child: icon);
  }

  void _signOut() {
    CampusDataScope.of(context).signOut();
    Navigator.of(context)
        .pushNamedAndRemoveUntil(Routes.login, (Route<dynamic> route) => false);
  }

  List<_NavItem> _items(UserRole role) {
    final String secondLabel = switch (role) {
      UserRole.admin => 'Administration',
      UserRole.teacher => 'Mes tâches',
      UserRole.student => 'Planning',
    };
    final IconData secondIcon = switch (role) {
      UserRole.admin => Icons.admin_panel_settings_outlined,
      UserRole.teacher => Icons.campaign_outlined,
      UserRole.student => Icons.calendar_month_outlined,
    };
    final IconData secondSelectedIcon = switch (role) {
      UserRole.admin => Icons.admin_panel_settings,
      UserRole.teacher => Icons.campaign,
      UserRole.student => Icons.calendar_month,
    };
    return <_NavItem>[
      const _NavItem(
        label: 'Accueil',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
      ),
      _NavItem(
        label: secondLabel,
        icon: secondIcon,
        selectedIcon: secondSelectedIcon,
      ),
      const _NavItem(
        label: 'Assistant',
        icon: Icons.auto_awesome_outlined,
        selectedIcon: Icons.auto_awesome,
      ),
      const _NavItem(
        label: 'Profil',
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
      ),
    ];
  }

  List<Widget> _screens(UserRole role) {
    final Widget workspace = switch (role) {
      UserRole.admin => const AdminScreen(),
      UserRole.teacher => const TeacherTasksScreen(),
      UserRole.student => PlannerScreen(
        onOpenAssistant: _openAssistant,
        clock: widget.aiClock,
      ),
    };
    return <Widget>[
      HomeScreen(onOpenAssistant: _openAssistant),
      workspace,
      AiAssistantScreen(service: widget.aiService, clock: widget.aiClock),
      const ProfileScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final CampusDataController data = CampusDataScope.of(context);
    final UserAccount? user = data.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Session expirée. Reconnectez-vous.')),
      );
    }
    final List<_NavItem> items = _items(user.role);
    final List<Widget> screens = _screens(user.role);
    final int safeIndex = _selectedIndex.clamp(0, screens.length - 1);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool useRail = constraints.maxWidth >= AppTheme.railBreakpoint;
        final bool extendedRail = constraints.maxWidth >= 1280;

        final Widget content = Column(
          children: <Widget>[
            SessionHeader(account: user, onSignOut: _signOut),
            const Divider(height: 1),
            Expanded(
              child: IndexedStack(index: safeIndex, children: screens),
            ),
          ],
        );

        if (!useRail) {
          return Scaffold(
            body: SafeArea(bottom: false, child: content),
            bottomNavigationBar: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant
                        .withValues(alpha: 0.7),
                  ),
                ),
              ),
              child: NavigationBar(
                selectedIndex: safeIndex,
                onDestinationSelected: _select,
                destinations: <NavigationDestination>[
                  for (int i = 0; i < items.length; i++)
                    NavigationDestination(
                      icon: _withBadge(user, Icon(items[i].icon), i),
                      selectedIcon: _withBadge(
                        user,
                        Icon(items[i].selectedIcon),
                        i,
                      ),
                      label: items[i].label,
                    ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          body: SafeArea(
            child: Row(
              children: <Widget>[
                _RailPanel(
                  width: extendedRail ? 232 : 96,
                  child: NavigationRail(
                    extended: extendedRail,
                    selectedIndex: safeIndex,
                    onDestinationSelected: _select,
                    labelType: extendedRail
                        ? NavigationRailLabelType.none
                        : NavigationRailLabelType.all,
                    leading: Padding(
                      padding: EdgeInsets.fromLTRB(
                        extendedRail ? 20 : 0,
                        10,
                        extendedRail ? 20 : 0,
                        18,
                      ),
                      child: _BrandMark(extended: extendedRail),
                    ),
                    destinations: <NavigationRailDestination>[
                      for (int i = 0; i < items.length; i++)
                        NavigationRailDestination(
                          icon: _withBadge(user, Icon(items[i].icon), i),
                          selectedIcon: _withBadge(
                            user,
                            Icon(items[i].selectedIcon),
                            i,
                          ),
                          label: Text(items[i].label),
                        ),
                    ],
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Fond dégradé doux derrière le rail de navigation.
class _RailPanel extends StatelessWidget {
  const _RailPanel({required this.width, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: width,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            theme.colorScheme.primaryContainer.withValues(alpha: 0.34),
            theme.colorScheme.surface,
          ],
        ),
      ),
      child: child,
    );
  }
}

/// Logo et nom de l'application affichés en tête du rail.
class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.extended});

  final bool extended;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const BrandLogo(size: 38),
        if (extended) ...<Widget>[
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              'CampusBuddy',
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
