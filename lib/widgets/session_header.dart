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
      color: theme.colorScheme.surface,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: <Color>[
              theme.colorScheme.primaryContainer.withValues(alpha: 0.42),
              theme.colorScheme.surface,
            ],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    theme.colorScheme.primary,
                    theme.colorScheme.secondary,
                  ],
                ),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(_icon, size: 20, color: Colors.white),
            ),
            const SizedBox(width: 11),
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
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
