import 'package:campus_buddy/data/database/password_hasher.dart';
import 'package:campus_buddy/models/school_class.dart';
import 'package:campus_buddy/models/school_group.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/utils/validators.dart';
import 'package:campus_buddy/widgets/form_sheet.dart';
import 'package:flutter/material.dart';

/// Feuille d'ajout ou de modification d'un compte étudiant / enseignant.
///
/// Les classes et groupes proviennent de SQLite. Aucun mot de passe par défaut
/// n'est prérempli : à la création, il est obligatoire ; en modification, un
/// champ vide conserve l'empreinte existante.
class AccountEditorSheet extends StatefulWidget {
  const AccountEditorSheet({
    required this.classes,
    required this.groups,
    this.account,
    super.key,
  });

  final UserAccount? account;
  final List<SchoolClass> classes;
  final List<SchoolGroup> groups;

  @override
  State<AccountEditorSheet> createState() => _AccountEditorSheetState();
}

class _AccountEditorSheetState extends State<AccountEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late UserRole _role;
  late bool _isActive;
  String? _classId;
  String? _groupId;
  late Set<String> _teacherClassIds;

  @override
  void initState() {
    super.initState();
    final UserAccount? account = widget.account;
    _nameController = TextEditingController(text: account?.name ?? '');
    _emailController = TextEditingController(text: account?.email ?? '');
    _passwordController = TextEditingController();
    _role = account?.role == UserRole.teacher
        ? UserRole.teacher
        : UserRole.student;
    _isActive = account?.isActive ?? true;
    _classId = account?.classId;
    _groupId = account?.groupId;
    _teacherClassIds = <String>{...account?.classIds ?? const <String>[]};
    if (_classId != null &&
        !widget.classes.any((SchoolClass item) => item.id == _classId)) {
      _classId = null;
    }
    if (_groupId != null &&
        !widget.groups.any((SchoolGroup item) => item.id == _groupId)) {
      _groupId = null;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  List<SchoolGroup> get _availableGroups => widget.groups
      .where((SchoolGroup group) => group.classId == _classId)
      .toList();

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final UserAccount? initial = widget.account;
    final String password = _passwordController.text.trim();
    final bool isStudent = _role == UserRole.student;
    final UserAccount account = UserAccount(
      id: initial?.id ?? 'user-${DateTime.now().microsecondsSinceEpoch}',
      name: _nameController.text.trim(),
      email: _emailController.text.trim().toLowerCase(),
      password: password,
      passwordHash: initial?.passwordHash,
      role: _role,
      classId: isStudent ? _classId : null,
      groupId: isStudent ? _groupId : null,
      className: isStudent
          ? widget.classes
                .where((SchoolClass item) => item.id == _classId)
                .map((SchoolClass item) => item.name)
                .firstOrNull
          : null,
      groupName: isStudent
          ? widget.groups
                .where((SchoolGroup item) => item.id == _groupId)
                .map((SchoolGroup item) => item.name)
                .firstOrNull
          : null,
      classIds: isStudent ? const <String>[] : _teacherClassIds.toList(),
      classNames: isStudent
          ? const <String>[]
          : widget.classes
                .where((SchoolClass item) => _teacherClassIds.contains(item.id))
                .map((SchoolClass item) => item.name)
                .toList(),
      isActive: _isActive,
      createdAt: initial?.createdAt,
    );
    Navigator.of(context).pop(account);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isCreation = widget.account == null;
    final bool isStudent = _role == UserRole.student;
    return FormSheet(
      formKey: _formKey,
      children: <Widget>[
        SheetHeader(
          icon: Icons.manage_accounts_outlined,
          title: isCreation ? 'Ajouter un compte' : 'Modifier le compte',
        ),
        const SizedBox(height: 12),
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
          controller: _emailController,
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
          controller: _passwordController,
          obscureText: true,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: isCreation
                ? 'Mot de passe'
                : 'Nouveau mot de passe (facultatif)',
            helperText: isCreation
                ? '8 caractères minimum, avec lettre et chiffre.'
                : 'Laisser vide pour conserver le mot de passe actuel.',
            prefixIcon: const Icon(Icons.lock_outline),
          ),
          validator: (String? value) {
            final String password = value?.trim() ?? '';
            if (isCreation && password.isEmpty) {
              return 'Saisissez un mot de passe.';
            }
            if (password.isNotEmpty) {
              return PasswordPolicy.validate(password);
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<UserRole>(
          initialValue: _role,
          decoration: const InputDecoration(
            labelText: 'Rôle',
            prefixIcon: Icon(Icons.badge_outlined),
          ),
          items: const <DropdownMenuItem<UserRole>>[
            DropdownMenuItem<UserRole>(
              value: UserRole.student,
              child: Text('Étudiant'),
            ),
            DropdownMenuItem<UserRole>(
              value: UserRole.teacher,
              child: Text('Enseignant'),
            ),
          ],
          onChanged: (UserRole? value) {
            if (value != null) setState(() => _role = value);
          },
        ),
        const SizedBox(height: 12),
        if (isStudent) ...<Widget>[
          DropdownButtonFormField<String?>(
            initialValue: _classId,
            decoration: const InputDecoration(
              labelText: 'Classe',
              prefixIcon: Icon(Icons.school_outlined),
            ),
            items: <DropdownMenuItem<String?>>[
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Aucune classe'),
              ),
              for (final SchoolClass schoolClass in widget.classes)
                DropdownMenuItem<String?>(
                  value: schoolClass.id,
                  child: Text(schoolClass.name),
                ),
            ],
            onChanged: (String? value) {
              setState(() {
                _classId = value;
                if (!_availableGroups.any(
                  (SchoolGroup group) => group.id == _groupId,
                )) {
                  _groupId = null;
                }
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _groupId,
            decoration: const InputDecoration(
              labelText: 'Groupe',
              prefixIcon: Icon(Icons.groups_outlined),
            ),
            items: <DropdownMenuItem<String?>>[
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Aucun groupe'),
              ),
              for (final SchoolGroup group in _availableGroups)
                DropdownMenuItem<String?>(
                  value: group.id,
                  child: Text(group.name),
                ),
            ],
            onChanged: _classId == null
                ? null
                : (String? value) => setState(() => _groupId = value),
          ),
        ] else ...<Widget>[
          Text('Classes affectées', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          if (widget.classes.isEmpty)
            Text(
              'Créez d’abord une classe dans l’onglet Classes.',
              style: theme.textTheme.bodySmall,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                for (final SchoolClass schoolClass in widget.classes)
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
        ],
        const SizedBox(height: 4),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.verified_user_outlined),
          title: const Text('Compte actif'),
          subtitle: const Text(
            'Un compte désactivé ne peut plus se connecter.',
          ),
          value: _isActive,
          onChanged: (bool value) => setState(() => _isActive = value),
        ),
        const SizedBox(height: 14),
        SheetActions(onSave: _save),
      ],
    );
  }
}
