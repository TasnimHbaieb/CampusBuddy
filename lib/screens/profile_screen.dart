import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/student_profile.dart';
import 'package:campus_buddy/services/platform_services.dart';
import 'package:campus_buddy/widgets/theme_mode_scope.dart';
import 'package:flutter/material.dart';

/// Écran profil : formulaire, préférences et services plateforme.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final StudentProfile _initial = MockData.initialProfile;
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late String _level;
  late List<String> _interests;
  late String _savedName;
  late String _savedLevel;
  bool _darkMode = false;
  bool _themeInitialized = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: _initial.name);
    _emailController = TextEditingController(text: _initial.email);
    _level = _initial.level;
    _interests = List<String>.of(_initial.interests);
    _savedName = _initial.name;
    _savedLevel = _initial.level;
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

  void _save() {
    final StudentProfile updated = _initial.copyWith(
      name: _nameController.text.trim().isEmpty
          ? _initial.name
          : _nameController.text.trim(),
      email: _emailController.text.trim(),
      level: _level,
      interests: _interests,
    );
    setState(() {
      _savedName = updated.name;
      _savedLevel = updated.level;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Profil de ${updated.name} enregistré.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _reset() {
    setState(() {
      _nameController.text = _initial.name;
      _emailController.text = _initial.email;
      _level = _initial.level;
      _interests = List<String>.of(_initial.interests);
      _savedName = _initial.name;
      _savedLevel = _initial.level;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Formulaire réinitialisé.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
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
      'Site du campus ouvert.',
      'Ouverture impossible.',
      ok,
    );
  }

  Future<void> _shareApp() async {
    final bool ok = await PlatformServices.share(
      'Découvrez CampusBuddy : événements, planning et services du campus !',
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

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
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
                  theme.colorScheme.tertiary,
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
                    onDoubleTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Avatar actualisé ✔'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    onLongPress: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Appui long : avatar de démonstration'),
                        ),
                      );
                    },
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
                        backgroundImage: AssetImage(_initial.avatarAsset),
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
                        _savedName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _emailController.text,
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
                          _savedLevel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        children: _interests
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.edit_outlined, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Informations personnelles',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nom complet',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Adresse e-mail',
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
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
                          (String level) => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Radio<String>(value: level),
                              Text(level, style: theme.textTheme.labelMedium),
                            ],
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
                                _interests = <String>[..._interests, interest];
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
        Card(
          child: Column(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.language),
                title: const Text('Site officiel du campus'),
                subtitle: const Text('Ouvrir dans le navigateur'),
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
        ),
      ],
    );
  }
}
