import 'package:campus_buddy/data/database/password_hasher.dart';
import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/school_class.dart';
import 'package:campus_buddy/models/school_group.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/routes.dart';
import 'package:campus_buddy/services/auth_service.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:campus_buddy/utils/validators.dart';
import 'package:campus_buddy/widgets/brand_logo.dart';
import 'package:flutter/material.dart';

/// Mode du formulaire d'authentification.
enum _AuthMode { signIn, signUp }

/// Écran d'accueil et d'authentification locale.
///
/// L'utilisateur choisit d'abord son espace (étudiant, enseignant ou
/// administration), puis se connecte ou crée son compte. Le premier
/// administrateur n'est jamais imposé : il peut être créé depuis l'espace
/// administration tant qu'aucun administrateur n'existe.
class LoginScreen extends StatefulWidget {
  const LoginScreen({this.authService, super.key});

  final AuthService? authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const List<UserRole> _roleOrder = <UserRole>[
    UserRole.student,
    UserRole.teacher,
    UserRole.admin,
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _signUpKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _signUpEmailController = TextEditingController();
  final TextEditingController _signUpPasswordController =
      TextEditingController();
  final TextEditingController _signUpConfirmationController =
      TextEditingController();
  final Set<String> _teacherClassIds = <String>{};

  _AuthMode _mode = _AuthMode.signIn;
  UserRole _role = UserRole.student;
  bool _obscurePassword = true;
  bool _obscureSignUpPassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _signUpError;
  String? _classId;
  String? _groupId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncClassSelection();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _signUpEmailController.dispose();
    _signUpPasswordController.dispose();
    _signUpConfirmationController.dispose();
    super.dispose();
  }

  /// Garde une classe de secours valide lorsque la liste des classes change.
  void _syncClassSelection() {
    final CampusDataController data = CampusDataScope.of(context);
    if (_classId == null && data.classes.isNotEmpty) {
      _classId = data.classes.first.id;
    }
    if (_classId != null &&
        !data.classes.any((SchoolClass item) => item.id == _classId)) {
      _classId = null;
    }
    if (_groupId != null &&
        !data.groups.any(
          (SchoolGroup item) => item.id == _groupId && item.classId == _classId,
        )) {
      _groupId = null;
    }
  }

  void _selectRole(UserRole role) {
    setState(() {
      _role = role;
      _errorMessage = null;
      _signUpError = null;
      if (_mode == _AuthMode.signUp) _syncClassSelection();
    });
  }

  void _switchMode(_AuthMode mode) {
    setState(() {
      _mode = mode;
      _errorMessage = null;
      _signUpError = null;
      if (mode == _AuthMode.signUp) _syncClassSelection();
    });
  }

  void _fillAccount(UserAccount account) {
    setState(() {
      _mode = _AuthMode.signIn;
      _role = account.role;
      _emailController.text = account.email;
      _passwordController.text = account.password.isNotEmpty
          ? account.password
          : MockData.demoPassword;
      _errorMessage = null;
      _signUpError = null;
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() => _errorMessage = 'Vérifiez les champs du formulaire.');
      return;
    }
    final CampusDataController data = CampusDataScope.of(context);
    final AuthService auth =
        widget.authService ??
        AuthService(accounts: data.accounts, repository: data.repository);
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final AuthResult result = await auth.signIn(
      _emailController.text,
      _passwordController.text,
    );
    if (!mounted) return;
    if (!result.isSuccess) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = result.error;
      });
      return;
    }
    if (result.account!.role != _role) {
      setState(() {
        _isSubmitting = false;
        _errorMessage =
            'Ce compte correspond à l’espace ${result.account!.role.label}. '
            'Sélectionnez cet espace pour vous connecter.';
      });
      return;
    }
    await data.signInPersisted(result.account!);
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    Navigator.of(context)
        .pushNamedAndRemoveUntil(Routes.home, (Route<dynamic> route) => false);
  }

  Future<void> _signUp() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    if (!(_signUpKey.currentState?.validate() ?? false)) {
      setState(() => _signUpError = 'Vérifiez les champs du formulaire.');
      return;
    }
    if (_role == UserRole.student && _classId == null) {
      setState(() => _signUpError = 'Choisissez votre classe.');
      return;
    }
    final CampusDataController data = CampusDataScope.of(context);
    setState(() {
      _isSubmitting = true;
      _signUpError = null;
    });
    final result = await data.registerAccount(
      name: _nameController.text,
      email: _signUpEmailController.text,
      password: _signUpPasswordController.text,
      confirmation: _signUpConfirmationController.text,
      role: _role,
      classId: _classId,
      groupId: _groupId,
      classIds: _teacherClassIds,
    );
    if (!mounted) return;
    if (!result.isSuccess) {
      setState(() {
        _isSubmitting = false;
        _signUpError = result.error;
      });
      return;
    }
    setState(() => _isSubmitting = false);
    Navigator.of(context)
        .pushNamedAndRemoveUntil(Routes.home, (Route<dynamic> route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CampusDataController data = CampusDataScope.of(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[
              theme.colorScheme.primaryContainer.withValues(alpha: 0.65),
              theme.colorScheme.surface,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final bool wide = constraints.maxWidth >= 780;
                    final Widget form = _buildAuthCard(theme, data);
                    final Widget side = _buildSidePanel(theme, data);
                    final Widget welcome = _buildWelcome(
                      theme,
                      showVisual: wide,
                    );
                    return wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: <Widget>[
                              Expanded(child: welcome),
                              const SizedBox(width: 28),
                              SizedBox(
                                width: 420,
                                child: Column(
                                  children: <Widget>[
                                    form,
                                    const SizedBox(height: 14),
                                    side,
                                  ],
                                ),
                              ),
                            ],
                          )
                        : Column(
                            children: <Widget>[
                              welcome,
                              const SizedBox(height: 20),
                              form,
                              const SizedBox(height: 14),
                              side,
                            ],
                          );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcome(ThemeData theme, {required bool showVisual}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const BrandLogo(size: 54),
            const SizedBox(width: 12),
            Text(
              'CampusBuddy',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'Bienvenue à\nl’ESC Sfax.',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'L’application des étudiantes de l’École Supérieure de Commerce de '
          'Sfax (Université de Sfax). Connectez-vous ou créez votre compte ; '
          'tout reste sur cet appareil.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            _badge(theme, Icons.school_outlined, '3 espaces'),
            _badge(theme, Icons.lock_outline, '100 % local'),
            _badge(theme, Icons.wifi_off_outlined, 'Sans réseau'),
          ],
        ),
        if (showVisual) ...<Widget>[
          const SizedBox(height: 26),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: theme.colorScheme.shadow.withValues(alpha: 0.2),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: SizedBox(
                height: 218,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Image.asset(
                      'assets/images/banner.png',
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.high,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[Color(0x000B2A2D), Color(0xCC0B2A2D)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 18,
                      right: 18,
                      bottom: 16,
                      child: Text(
                        'L’ESC Sfax dans votre poche.',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _badge(ThemeData theme, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuthCard(ThemeData theme, CampusDataController data) {
    final bool signUp = _mode == _AuthMode.signUp;
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    signUp
                        ? Icons.person_add_alt_1_outlined
                        : Icons.login_outlined,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        signUp ? 'Créer un compte' : 'Connexion',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        signUp
                            ? 'Choisissez votre espace et vos informations.'
                            : 'Choisissez votre espace, puis connectez-vous.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildRoleSelector(theme),
            const SizedBox(height: 8),
            Text(
              _role.description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (signUp)
              _buildSignUpForm(theme, data)
            else
              _buildSignInForm(theme, data),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleSelector(ThemeData theme) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final UserRole role in _roleOrder)
          ChoiceChip(
            selected: _role == role,
            showCheckmark: false,
            avatar: Icon(
              _roleIcon(role),
              size: 18,
              color: _role == role
                  ? theme.colorScheme.onSecondaryContainer
                  : theme.colorScheme.onSurfaceVariant,
            ),
            label: Text(role.label),
            selectedColor: theme.colorScheme.secondaryContainer,
            onSelected: (_) => _selectRole(role),
          ),
      ],
    );
  }

  Widget _buildSignInForm(ThemeData theme, CampusDataController data) {
    if (_role == UserRole.admin && data.requiresAdminSetup) {
      return _buildAdminSetupPrompt(theme);
    }
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Adresse e-mail',
              prefixIcon: Icon(Icons.mail_outline),
            ),
            validator: Validators.email,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.password],
            onFieldSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Mot de passe',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _obscurePassword
                    ? 'Afficher le mot de passe'
                    : 'Masquer le mot de passe',
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (String? value) {
              if (value == null || value.trim().isEmpty) {
                return 'Saisissez votre mot de passe.';
              }
              if (value.trim().length < 6) {
                return '6 caractères minimum.';
              }
              return null;
            },
          ),
          if (_errorMessage != null) ...<Widget>[
            const SizedBox(height: 12),
            _ErrorBanner(message: _errorMessage!),
          ],
          const SizedBox(height: 18),
          _SubmitButton(
            busy: _isSubmitting,
            icon: Icons.login,
            label: 'Se connecter',
            busyLabel: 'Connexion…',
            onPressed: _submit,
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: _isSubmitting
                ? null
                : () => _switchMode(_AuthMode.signUp),
            child: const Text('Pas encore de compte ? Créer un compte'),
          ),
        ],
      ),
    );
  }

  Widget _buildSignUpForm(ThemeData theme, CampusDataController data) {
    if (_role == UserRole.admin && data.hasAdmin) {
      return _buildAdminExistsNotice(theme, data);
    }
    return Form(
      key: _signUpKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (_role == UserRole.admin) ...<Widget>[
            _AdminNotice(
              icon: Icons.shield_outlined,
              message:
                  'Le premier compte administrateur est créé une seule fois. '
                  'Il pourra ensuite gérer les comptes, les classes et les '
                  'événements depuis son espace.',
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _nameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Nom complet',
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: Validators.name,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _signUpEmailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Adresse e-mail',
              prefixIcon: Icon(Icons.mail_outline),
            ),
            validator: Validators.email,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _signUpPasswordController,
            obscureText: _obscureSignUpPassword,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: 'Mot de passe',
              helperText: '8 caractères minimum, avec lettre et chiffre.',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _obscureSignUpPassword
                    ? 'Afficher le mot de passe'
                    : 'Masquer le mot de passe',
                onPressed: () => setState(
                  () => _obscureSignUpPassword = !_obscureSignUpPassword,
                ),
                icon: Icon(
                  _obscureSignUpPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: PasswordPolicy.validate,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _signUpConfirmationController,
            obscureText: true,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _signUp(),
            decoration: const InputDecoration(
              labelText: 'Confirmer le mot de passe',
              prefixIcon: Icon(Icons.lock_reset_outlined),
            ),
            validator: (String? value) =>
                Validators.confirmation(value, _signUpPasswordController.text),
          ),
          if (_role == UserRole.student) ...<Widget>[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey<String>('class-${_classId ?? ''}'),
              initialValue: _classId,
              decoration: const InputDecoration(
                labelText: 'Classe',
                prefixIcon: Icon(Icons.school_outlined),
              ),
              items: <DropdownMenuItem<String>>[
                for (final SchoolClass schoolClass in data.classes)
                  DropdownMenuItem<String>(
                    value: schoolClass.id,
                    child: Text(schoolClass.name),
                  ),
              ],
              validator: (String? value) =>
                  value == null ? 'Choisissez votre classe.' : null,
              onChanged: (String? value) {
                setState(() {
                  _classId = value;
                  _groupId = null;
                });
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey<String>('group-${_classId ?? ''}'),
              initialValue: _groupId,
              decoration: const InputDecoration(
                labelText: 'Groupe (facultatif)',
                prefixIcon: Icon(Icons.groups_outlined),
              ),
              items: <DropdownMenuItem<String>>[
                for (final SchoolGroup group in data.groups)
                  if (group.classId == _classId)
                    DropdownMenuItem<String>(
                      value: group.id,
                      child: Text(group.name),
                    ),
              ],
              onChanged: (String? value) {
                setState(() => _groupId = value);
              },
            ),
          ],
          if (_role == UserRole.teacher) ...<Widget>[
            const SizedBox(height: 12),
            Text('Classes enseignées', style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            if (data.classes.isEmpty)
              Text(
                'Aucune classe disponible pour le moment.',
                style: theme.textTheme.bodySmall,
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  for (final SchoolClass schoolClass in data.classes)
                    FilterChip(
                      label: Text(schoolClass.name),
                      selected: _teacherClassIds.contains(schoolClass.id),
                      onSelected: (bool selected) {
                        setState(() {
                          if (selected) {
                            _teacherClassIds.add(schoolClass.id);
                          } else {
                            _teacherClassIds.remove(schoolClass.id);
                          }
                        });
                      },
                    ),
                ],
              ),
            const SizedBox(height: 4),
            Text(
              'Vous pourrez aussi être affecté à d’autres classes par '
              'l’administration.',
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (_signUpError != null) ...<Widget>[
            const SizedBox(height: 12),
            _ErrorBanner(message: _signUpError!),
          ],
          const SizedBox(height: 18),
          _SubmitButton(
            busy: _isSubmitting,
            icon: _role == UserRole.admin
                ? Icons.verified_user_outlined
                : Icons.person_add_alt_1_outlined,
            label: _role == UserRole.admin
                ? 'Créer le compte administration'
                : 'Créer mon compte',
            busyLabel: 'Création…',
            onPressed: _signUp,
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: _isSubmitting
                ? null
                : () => _switchMode(_AuthMode.signIn),
            child: const Text('J’ai déjà un compte'),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminSetupPrompt(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _AdminNotice(
          icon: Icons.rocket_launch_outlined,
          message:
              'Aucun administrateur n’a encore été créé sur cet appareil. '
              'Créez le compte administration pour gérer les comptes, les '
              'classes et les événements. Les comptes étudiant et enseignant '
              'restent utilisables dès maintenant.',
        ),
        const SizedBox(height: 16),
        _SubmitButton(
          busy: false,
          icon: Icons.verified_user_outlined,
          label: 'Créer le compte administration',
          busyLabel: 'Création…',
          onPressed: () => _switchMode(_AuthMode.signUp),
        ),
        const SizedBox(height: 4),
        Text(
          'Vous pouvez aussi choisir l’espace Étudiant ou Enseignant pour '
          'vous connecter immédiatement avec un compte de démonstration.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildAdminExistsNotice(ThemeData theme, CampusDataController data) {
    final List<UserAccount> admins = data.accounts
        .where((UserAccount account) => account.role == UserRole.admin)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _AdminNotice(
          icon: Icons.verified_user_outlined,
          message:
              'Un administrateur est déjà configuré sur cet appareil. '
              'Connectez-vous avec son adresse e-mail et son mot de passe.',
        ),
        if (admins.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          for (final UserAccount admin in admins)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 16,
                child: Icon(_roleIcon(admin.role), size: 17),
              ),
              title: Text(admin.name, style: theme.textTheme.labelMedium),
              subtitle: Text(admin.email),
            ),
        ],
        const SizedBox(height: 8),
        _SubmitButton(
          busy: false,
          icon: Icons.login,
          label: 'Se connecter',
          busyLabel: 'Connexion…',
          onPressed: () => _switchMode(_AuthMode.signIn),
        ),
      ],
    );
  }

  Widget _buildSidePanel(ThemeData theme, CampusDataController data) {
    if (_role != UserRole.admin) {
      return _buildDemoAccounts(theme, data);
    }
    if (data.hasAdmin) {
      final List<UserAccount> admins = data.accounts
          .where((UserAccount account) => account.role == UserRole.admin)
          .toList();
      return _infoCard(
        icon: Icons.admin_panel_settings_outlined,
        title: 'Espace administration',
        children: <Widget>[
          Text(
            'Un compte administration protège la gestion du campus. '
            'Connectez-vous avec ses identifiants pour modifier les comptes, '
            'les classes et les événements.',
            style: theme.textTheme.bodySmall,
          ),
          if (admins.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            for (final UserAccount admin in admins)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 16,
                  child: Icon(_roleIcon(admin.role), size: 17),
                ),
                title: Text(admin.name, style: theme.textTheme.labelMedium),
                subtitle: Text(admin.email),
              ),
          ],
        ],
      );
    }
    return _infoCard(
      icon: Icons.rocket_launch_outlined,
      title: 'Première utilisation',
      children: <Widget>[
        Text(
          'Le compte administration n’existe pas encore. Créez-le depuis le '
          'formulaire ci-contre : il sera le seul à pouvoir gérer le campus.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () {
              setState(() {
                _role = UserRole.admin;
                _mode = _AuthMode.signUp;
                _signUpError = null;
                _errorMessage = null;
              });
            },
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: const Text('Créer le compte administration'),
          ),
        ),
      ],
    );
  }

  Widget _buildDemoAccounts(ThemeData theme, CampusDataController data) {
    // Seuls les comptes semés avec l'application sont de vraies
    // démonstrations : les comptes créés par l'utilisateur ne doivent pas
    // laisser croire que le mot de passe de démonstration fonctionne.
    final List<UserAccount> accounts = data.accounts
        .where(
          (UserAccount account) =>
              account.role == _role && account.id.startsWith('user-'),
        )
        .toList();
    return _infoCard(
      icon: Icons.science_outlined,
      title: 'Comptes de démonstration fictifs',
      bottom: 10,
      children: <Widget>[
        Text(
          'Mot de passe commun : ${MockData.demoPassword}',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 4),
        if (accounts.isEmpty)
          Text(
            'Aucun compte ${_role.label.toLowerCase()} de démonstration sur '
            'cet appareil. Utilisez « Créer un compte » pour en ajouter un.',
            style: theme.textTheme.bodySmall,
          )
        else
          for (final UserAccount account in accounts)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 16,
                child: Icon(_roleIcon(account.role), size: 17),
              ),
              title: Text(account.name, style: theme.textTheme.labelMedium),
              subtitle: Text(account.email),
              trailing: const Icon(Icons.arrow_forward_ios, size: 13),
              onTap: () => _fillAccount(account),
            ),
      ],
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String title,
    required List<Widget> children,
    double bottom = 12,
  }) {
    final ThemeData theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 12, 14, bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, size: 18, color: theme.colorScheme.tertiary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...children,
          ],
        ),
      ),
    );
  }

  IconData _roleIcon(UserRole role) => switch (role) {
    UserRole.admin => Icons.admin_panel_settings_outlined,
    UserRole.teacher => Icons.co_present_outlined,
    UserRole.student => Icons.school_outlined,
  };
}

/// Encart d'information encadré, commun aux formulaires d'inscription.
class _AdminNotice extends StatelessWidget {
  const _AdminNotice({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: theme.colorScheme.onSecondaryContainer, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({
    required this.busy,
    required this.icon,
    required this.label,
    required this.busyLabel,
    required this.onPressed,
  });

  final bool busy;
  final IconData icon;
  final String label;
  final String busyLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ElevatedButton.icon(
        onPressed: busy ? null : onPressed,
        icon: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(icon),
        label: Text(busy ? busyLabel : label),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.error_outline,
            color: theme.colorScheme.onErrorContainer,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
