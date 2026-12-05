import 'package:campus_buddy/data/database/password_hasher.dart';
import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/routes.dart';
import 'package:campus_buddy/services/auth_service.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:campus_buddy/utils/validators.dart';
import 'package:flutter/material.dart';

/// Écran de connexion local aux trois sessions de démonstration.
///
/// Aucun appel réseau : les comptes sont fictifs et stockés dans `MockData`.
/// Le formulaire valide les champs avant de déléguer la vérification à
/// [AuthService].
class LoginScreen extends StatefulWidget {
  const LoginScreen({this.authService, super.key});

  final AuthService? authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _setupKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _setupEmailController = TextEditingController();
  final TextEditingController _setupPasswordController =
      TextEditingController();
  final TextEditingController _setupConfirmationController =
      TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _setupError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _setupEmailController.dispose();
    _setupPasswordController.dispose();
    _setupConfirmationController.dispose();
    super.dispose();
  }

  void _fillAccount(UserAccount account) {
    setState(() {
      _emailController.text = account.email;
      _passwordController.text = account.password.isNotEmpty
          ? account.password
          : MockData.demoPassword;
      _errorMessage = null;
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
    await data.signInPersisted(result.account!);
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    Navigator.of(context)
        .pushNamedAndRemoveUntil(Routes.home, (Route<dynamic> route) => false);
  }

  Future<void> _createAdmin() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    if (!(_setupKey.currentState?.validate() ?? false)) {
      setState(() => _setupError = 'Vérifiez les champs du formulaire.');
      return;
    }
    final CampusDataController data = CampusDataScope.of(context);
    setState(() {
      _isSubmitting = true;
      _setupError = null;
    });
    final result = await data.createInitialAdmin(
      name: _nameController.text,
      email: _setupEmailController.text,
      password: _setupPasswordController.text,
      confirmation: _setupConfirmationController.text,
    );
    if (!mounted) return;
    if (!result.isSuccess) {
      setState(() {
        _isSubmitting = false;
        _setupError = result.error;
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
    final bool setupRequired = data.requiresAdminSetup;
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
                    final Widget form = setupRequired
                        ? _buildSetupForm(theme)
                        : _buildForm(theme);
                    final Widget accounts = setupRequired
                        ? _buildSetupNotice(theme)
                        : _buildDemoAccounts(theme, data);
                    return wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: <Widget>[
                              Expanded(child: _buildWelcome(theme)),
                              const SizedBox(width: 28),
                              SizedBox(
                                width: 400,
                                child: Column(
                                  children: <Widget>[
                                    form,
                                    const SizedBox(height: 14),
                                    accounts,
                                  ],
                                ),
                              ),
                            ],
                          )
                        : Column(
                            children: <Widget>[
                              _buildWelcome(theme),
                              const SizedBox(height: 20),
                              form,
                              const SizedBox(height: 14),
                              accounts,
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

  Widget _buildWelcome(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Image.asset('assets/images/logo.png', width: 54, height: 54),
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
          'Un campus, trois espaces.',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Connectez-vous pour retrouver les événements, le planning et les '
          'outils adaptés à votre rôle. Les comptes ci-contre sont fictifs et '
          'servent uniquement à la démonstration.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: UserRole.values
              .map(
                (UserRole role) => Chip(
                  avatar: Icon(_roleIcon(role), size: 18),
                  label: Text(role.label),
                  visualDensity: VisualDensity.compact,
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildForm(ThemeData theme) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Connexion',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Session locale · données de démonstration',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSetupForm(ThemeData theme) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _setupKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    Icons.admin_panel_settings_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Premier administrateur',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Cette étape n’apparaît qu’une seule fois, à la création de la '
                'base locale.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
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
                controller: _setupEmailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Adresse e-mail',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
                validator: Validators.email,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _setupPasswordController,
                obscureText: true,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Mot de passe',
                  prefixIcon: Icon(Icons.lock_outline),
                  helperText: '8 caractères minimum, avec lettre et chiffre.',
                ),
                validator: PasswordPolicy.validate,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _setupConfirmationController,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _createAdmin(),
                decoration: const InputDecoration(
                  labelText: 'Confirmer le mot de passe',
                  prefixIcon: Icon(Icons.lock_reset_outlined),
                ),
                validator: (String? value) => Validators.confirmation(
                  value,
                  _setupPasswordController.text,
                ),
              ),
              if (_setupError != null) ...<Widget>[
                const SizedBox(height: 12),
                _ErrorBanner(message: _setupError!),
              ],
              const SizedBox(height: 18),
              _SubmitButton(
                busy: _isSubmitting,
                icon: Icons.verified_user_outlined,
                label: 'Créer l’administrateur',
                busyLabel: 'Création…',
                onPressed: _createAdmin,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSetupNotice(ThemeData theme) {
    return _infoCard(
      icon: Icons.shield_outlined,
      title: 'Base locale sécurisée',
      children: <Widget>[
        Text(
          'Les mots de passe sont hachés (PBKDF2 + sel) et jamais stockés '
          'en clair. Les comptes enseignant et étudiant de démonstration '
          'restent disponibles avec le mot de passe '
          '« ${MockData.demoPassword} ».',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildDemoAccounts(ThemeData theme, CampusDataController data) {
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
        for (final UserAccount account in data.accounts)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              radius: 16,
              child: Icon(_roleIcon(account.role), size: 17),
            ),
            title: Text(
              '${account.role.label} · ${account.name}',
              style: theme.textTheme.labelMedium,
            ),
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
