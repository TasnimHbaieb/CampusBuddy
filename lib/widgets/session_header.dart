import 'package:campus_buddy/models/user_account.dart';
import 'package:flutter/material.dart';

/// Bandeau de session commun aux trois espaces.
///
/// Il rend le rôle visible et propose une déconnexion qui repart de l'écran de
/// connexion sans conserver d'historique de navigation.
class SessionHeader extends StatelessWidget {
  const SessionHeader({
    required this.account,
    required this.onSignOut,
    super.key,
  });

  final UserAccount account;
  final VoidCallback onSignOut;

  IconData get _icon => switch (account.role) {
    UserRole.admin => Icons.admin_panel_settings_outlined,
    UserRole.teacher => Icons.co_present_outlined,
    UserRole.student => Icons.school_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
        child: Row(
          children: <Widget>[
            CircleAvatar(
              radius: 17,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                _icon,
                size: 18,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    account.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${account.role.label} · session locale fictive',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: onSignOut,
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Déconnexion'),
            ),
          ],
        ),
      ),
    );
  }
}
