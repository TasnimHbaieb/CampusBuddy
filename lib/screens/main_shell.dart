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
import 'package:campus_buddy/widgets/session_header.dart';
import 'package:flutter/material.dart';

/// Coque principale : onglets et écrans adaptés au rôle de la session.
class MainShell extends StatefulWidget {
  const MainShell({this.aiService, this.aiClock, super.key});

  /// Dépendances facultatives injectées par les tests et les captures.
  final AiService? aiService;
  final DateTime Function()? aiClock;

  @override
  State<MainShell> createState() => _MainShellState();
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

  void _signOut() {
    CampusDataScope.of(context).signOut();
    Navigator.of(context)
        .pushNamedAndRemoveUntil(Routes.login, (Route<dynamic> route) => false);
  }

  List<NavigationDestination> _destinations(UserRole role) {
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
    return <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_rounded),
        label: 'Accueil',
      ),
      NavigationDestination(
        icon: Icon(secondIcon),
        selectedIcon: Icon(secondSelectedIcon),
        label: secondLabel,
      ),
      const NavigationDestination(
        icon: Icon(Icons.auto_awesome_outlined),
        selectedIcon: Icon(Icons.auto_awesome),
        label: 'Assistant',
      ),
      const NavigationDestination(
        icon: Icon(Icons.person_outline),
        selectedIcon: Icon(Icons.person),
        label: 'Profil',
      ),
    ];
  }

  List<Widget> _screens(UserRole role) {
    final Widget workspace = switch (role) {
      UserRole.admin => const AdminScreen(),
      UserRole.teacher => const TeacherTasksScreen(),
      UserRole.student => PlannerScreen(onOpenAssistant: _openAssistant),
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
    final List<Widget> screens = _screens(user.role);
    final int safeIndex = _selectedIndex.clamp(0, screens.length - 1);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            SessionHeader(account: user, onSignOut: _signOut),
            const Divider(height: 1),
            Expanded(
              child: IndexedStack(index: safeIndex, children: screens),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: _select,
        destinations: _destinations(user.role),
      ),
    );
  }
}
