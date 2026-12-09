import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/student_profile.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/services/permission_service.dart';
import 'package:campus_buddy/services/platform_services.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:campus_buddy/utils/validators.dart';
import 'package:campus_buddy/widgets/app_snack_bar.dart';
import 'package:campus_buddy/widgets/confirm_dialog.dart';
import 'package:campus_buddy/widgets/theme_mode_scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Écran profil : formulaire validé, préférences et services plateforme.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final StudentProfile _initial = MockData.initialProfile;
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late StudentProfile _profile;
  late String _level;
  late List<String> _interests;
  bool _darkMode = false;
  bool _themeInitialized = false;

  @override
  void initState() {
    super.initState();
    _profile = _initial;
    _nameController = TextEditingController(text: _profile.name);
    _emailController = TextEditingController(text: _profile.email);
    _level = _profile.level;
    _interests = List<String>.of(_profile.interests);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_themeInitialized) {
      _darkMode = Theme.of(context).brightness == Brightness.dark;
      _themeInitialized = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  bool get _isDirty =>
      _nameController.text.trim() != _profile.name ||
      _emailController.text.trim() != _profile.email ||
      _level != _profile.level ||
      !setEquals(_interests.toSet(), _profile.interests.toSet());

  void _showSnackBar(String message) => showAppSnackBar(context, message);

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final StudentProfile updated = _profile.copyWith(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      level: _level,
      interests: List<String>.of(_interests),
    );
    CampusDataScope.of(context).updateProfile(updated);
    setState(() => _profile = updated);
    _showSnackBar('Profil de ${updated.name} enregistré.');
  }

  Future<void> _reset() async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Réinitialiser le profil ?',
      message:
          'Les modifications non enregistrées seront perdues et le profil '
          'reviendra à ses valeurs d’origine.',
      confirmLabel: 'Réinitialiser',
    );
    if (!confirmed || !mounted) return;
    _formKey.currentState?.reset();
    CampusDataScope.of(context).resetProfile();
    setState(() {
      _profile = _initial;
      _nameController.text = _initial.name;
      _emailController.text = _initial.email;
      _level = _initial.level;
      _interests = List<String>.of(_initial.interests);
    });
    _showSnackBar('Formulaire réinitialisé.');
  }

  void _setDarkMode(bool value) {
    setState(() => _darkMode = value);
    ThemeModeScope.of(context).notifier.value = value
        ? ThemeMode.dark
        : ThemeMode.light;
  }

  Future<void> _openSite() async {
    final bool ok = await PlatformServices.openUrl(MockData.campusSite);
    if (!mounted) return;
    PlatformServices.showResultSnackBar(
      context,
      'Site de l’ESC Sfax ouvert.',
      'Ouverture impossible.',
      ok,
    );
  }

  Future<void> _shareApp() async {
    final bool ok = await PlatformServices.share(
      'Découvrez CampusBuddy : l’application des étudiantes de l’ESC Sfax '
      'pour les événements, le planning et les services du campus !',
      subject: 'CampusBuddy',
    );
    if (!mounted) return;
    PlatformServices.showResultSnackBar(
      context,
      'Partage effectué.',
      'Partage annulé.',
      ok,
    );
  }

  Future<void> _previewAvatar() {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Photo de profil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CircleAvatar(
              radius: 56,
              backgroundImage: AssetImage(_profile.avatarAsset),
            ),
            const SizedBox(height: 16),
            const Text(
              'CampusBuddy utilise une photo locale de démonstration. '
              'Aucune autorisation de galerie n’est nécessaire.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CampusDataController data = CampusDataScope.of(context);
    if (!PermissionService.canManageProfile(data.currentUser)) {
      return _buildReadOnlyProfile(theme, data.currentUser);
    }
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: SingleChildScrollView(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool wide = constraints.maxWidth >= 720;
                final List<Widget> columns = <Widget>[
                  if (wide)
                    SizedBox(width: 320, child: _buildIdentityCard(theme))
                  else
                    _buildIdentityCard(theme),
                  if (wide) const SizedBox(width: 20),
                  if (wide)
                    Expanded(child: _buildForm(theme))
                  else
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: _buildForm(theme),
                    ),
                ];
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: columns,
                        )
                      : Column(children: columns),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReadOnlyProfile(ThemeData theme, UserAccount? account) {
    if (account == null) {
      return const Center(child: Text('Aucune session active.'));
    }
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 38,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Icon(
                            account.role == UserRole.admin
                                ? Icons.admin_panel_settings_outlined
                                : Icons.co_present_outlined,
                            size: 38,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          account.name,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(account.email, style: theme.textTheme.bodySmall),
                        const SizedBox(height: 4),
                        Text(
                          '${MockData.campusShortName} · ${MockData.universityName}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Chip(
                          avatar: const Icon(Icons.badge_outlined, size: 18),
                          label: Text(account.role.label),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          account.role.description,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (account.group != null) ...<Widget>[
                          const SizedBox(height: 8),
                          Text(
                            'Groupe : ${account.group}',
                            style: theme.textTheme.labelLarge,
                          ),
                        ],
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.info_outline,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Le formulaire de profil est réservé à la '
                                  'session étudiante. Utilisez le bandeau de '
                                  'session pour changer de compte.',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildActionsCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIdentityCard(ThemeData theme) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            height: 92,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: <Color>[
                  theme.colorScheme.primary,
                  const Color(0xFF0A3F46),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Transform.translate(
                  offset: const Offset(0, -38),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(60),
                    onDoubleTap: _previewAvatar,
                    onLongPress: () => _showSnackBar(
                      'Avatar local de démonstration, aucune galerie requise.',
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        shape: BoxShape.circle,
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 42,
                        backgroundImage: AssetImage(_profile.avatarAsset),
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        _profile.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _profile.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _profile.level,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            Icons.school_outlined,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${MockData.campusName} · ${MockData.universityName}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: _profile.interests
                            .map(
                              (String interest) => Chip(
                                label: Text(
                                  interest,
                                  style: theme.textTheme.labelSmall,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.edit_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Informations personnelles',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_isDirty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.tertiaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Non enregistré',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onTertiaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Nom complet',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (String? value) {
                      final String name = value?.trim() ?? '';
                      if (name.isEmpty) return 'Saisissez votre nom complet.';
                      if (name.length < 2) {
                        return 'Le nom doit contenir au moins 2 caractères.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Adresse e-mail',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 16),
                  Text('Niveau d’étude', style: theme.textTheme.labelLarge),
                  RadioGroup<String>(
                    groupValue: _level,
                    onChanged: (String? value) {
                      if (value != null) setState(() => _level = value);
                    },
                    child: Wrap(
                      children: StudentProfile.levels
                          .map(
                            (String level) => InkWell(
                              onTap: () => setState(() => _level = level),
                              borderRadius: BorderRadius.circular(20),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Radio<String>(value: level),
                                  Text(
                                    level,
                                    style: theme.textTheme.labelMedium,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Centres d’intérêt', style: theme.textTheme.labelLarge),
                  Column(
                    children: StudentProfile.availableInterests
                        .map(
                          (String interest) => CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              interest,
                              style: theme.textTheme.bodyMedium,
                            ),
                            value: _interests.contains(interest),
                            onChanged: (bool? checked) {
                              setState(() {
                                if (checked ?? false) {
                                  _interests = <String>[
                                    ..._interests,
                                    interest,
                                  ];
                                } else {
                                  _interests = _interests
                                      .where((String i) => i != interest)
                                      .toList();
                                }
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 4),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('Mode sombre'),
                    subtitle: const Text('S’applique à toute l’application'),
                    value: _darkMode,
                    onChanged: _setDarkMode,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _save,
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Enregistrer'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      TextButton(
                        onPressed: _reset,
                        child: const Text('Réinitialiser'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        _buildActionsCard(),
      ],
    );
  }

  Widget _buildActionsCard() {
    return Card(
      child: Column(
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Site de l’ESC Sfax'),
            subtitle: const Text('escs.rnu.tn · Université de Sfax'),
            trailing: const Icon(Icons.open_in_new),
            onTap: _openSite,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.ios_share),
            title: const Text('Partager CampusBuddy'),
            subtitle: const Text('Intention de partage native'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _shareApp,
          ),
        ],
      ),
    );
  }
}
