import 'package:flutter/material.dart';

/// Conteneur commun des feuilles de formulaire (padding, `Form`, scroll).
class FormSheet extends StatelessWidget {
  const FormSheet({required this.formKey, required this.children, super.key});

  final GlobalKey<FormState> formKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// En-tête de feuille : icône, titre et bouton de fermeture.
class SheetHeader extends StatelessWidget {
  const SheetHeader({required this.icon, required this.title, super.key});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Fermer',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close),
        ),
      ],
    );
  }
}

/// Ligne d'actions « Annuler » / « Enregistrer ».
class SheetActions extends StatelessWidget {
  const SheetActions({
    required this.onSave,
    this.saveIcon = Icons.check,
    this.saveLabel = 'Enregistrer',
    this.saveEnabled = true,
    super.key,
  });

  final VoidCallback onSave;
  final IconData saveIcon;
  final String saveLabel;
  final bool saveEnabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: saveEnabled ? onSave : null,
            icon: Icon(saveIcon),
            label: Text(saveLabel),
          ),
        ),
      ],
    );
  }
}
